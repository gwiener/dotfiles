-- Neovim's side of Rex's file link picker (rex/.config/rex/file_links.lua).
--
-- In a Rex pane, Neovim listens on a socket named after the pane, so the
-- picker can tell which panes run an editor and send the chosen file to one:
--   nvim --server <socket> --remote-expr "v:lua.require'rex-server'.open(...)"
local M = {}

-- Keep in step with SOCKET_DIR in rex/.config/rex/file_links.lua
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

listen()

return M
