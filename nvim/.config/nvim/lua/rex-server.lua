-- Neovim's side of Rex's file link and buffer mention pickers
-- (rex/.config/rex/file_links.lua, rex/.config/rex/buffer_mentions.lua), and
-- of the unsaved-edits check that guards Claude Code's edits
-- (nvim/.local/bin/nvim-unsaved).
--
-- In a Rex pane, Neovim listens on a socket named after the pane, so the
-- pickers can tell which panes run an editor and call into one:
--   nvim --server <socket> --remote-expr "v:lua.require'rex-server'.open(...)"
--   nvim --server <socket> --remote-expr "v:lua.require'rex-server'.buffers()"
--   nvim --server <socket> --remote-expr "v:lua.require'rex-server'.modified(...)"
local M = {}

-- Keep in step with SOCKET_DIR in rex/.config/rex/nvim_panes.lua and
-- nvim/.local/bin/nvim-unsaved
local SOCKET_DIR = vim.fs.joinpath(vim.env.HOME, ".local/state/nvim/rex")

--- Whether a live Neovim already listens on `socket`
---@param socket string
---@return boolean
local function is_live(socket)
  local ok, chan = pcall(vim.fn.sockconnect, "pipe", socket, { rpc = true })
  if ok and chan > 0 then
    vim.fn.chanclose(chan)
    return true
  end
  return false
end

--- Listen on this pane's socket, unless another editor already does, such as
--- the Neovim whose :terminal this one runs in.
local function listen()
  local block = vim.env.REX_BLOCK
  if not block then
    return
  end
  local socket = vim.fs.joinpath(SOCKET_DIR, block:gsub("^block:", "") .. ".sock")
  if vim.uv.fs_stat(socket) then
    if is_live(socket) then
      return
    end
    os.remove(socket) -- left behind by an editor that crashed
  end
  vim.fn.mkdir(SOCKET_DIR, "p")
  pcall(vim.fn.serverstart, socket)
end

--- Open `path` and put the cursor at `line` and `col`, both 1-based; 0 keeps
--- the cursor where the file has it. Shows the file's window if one has it.
---@param path string
---@param line integer
---@param col integer
---@return string
function M.open(path, line, col)
  -- Run outside the RPC request, which may arrive in any mode
  vim.schedule(function()
    vim.cmd.stopinsert()
    vim.cmd("drop " .. vim.fn.fnameescape(path))
    if line > 0 then
      vim.cmd("normal! m'")
      vim.fn.cursor(line, math.max(col, 1))
      vim.cmd("normal! zvzz")
    end
  end)
  return ""
end

--- The files open in listed buffers, as a JSON list of absolute paths: the
--- current buffer first, then the rest, most recently used first.
---@return string
function M.buffers()
  local current = vim.api.nvim_get_current_buf()
  local infos = vim.tbl_filter(function(info)
    return info.name ~= "" and vim.bo[info.bufnr].buftype == ""
  end, vim.fn.getbufinfo({ buflisted = 1 }))
  table.sort(infos, function(a, b)
    if (a.bufnr == current) ~= (b.bufnr == current) then
      return a.bufnr == current
    end
    return a.lastused > b.lastused
  end)
  return vim.json.encode(vim.tbl_map(function(info)
    return info.name
  end, infos))
end

--- The files under `root` that have unsaved changes, as a JSON list of
--- absolute paths. Paths are compared with symlinks resolved, so a file opened
--- through a stowed link still counts as being in its repo. Asked by
--- nvim-unsaved (nvim/.local/bin/nvim-unsaved) before an agent edits files.
---@param root string
---@return string
function M.modified(root)
  root = vim.uv.fs_realpath(root) or root
  local paths = {}
  for _, info in ipairs(vim.fn.getbufinfo({ bufmodified = 1 })) do
    if info.name ~= "" and vim.bo[info.bufnr].buftype == "" then
      local path = vim.uv.fs_realpath(info.name) or info.name
      if path == root or path:sub(1, #root + 1) == root .. "/" then
        paths[#paths + 1] = path
      end
    end
  end
  return vim.json.encode(paths)
end

listen()

return M
