-- Helpers shared by the Rex plugins that talk to Neovim running in panes
-- (file_links.lua, buffer_mentions.lua).
--
-- Neovim in a Rex pane listens on a socket named after the pane
-- (nvim/.config/nvim/lua/rex-server.lua), so a plugin can tell which panes run
-- an editor and call into it with `nvim --server <socket> --remote-expr`.

local M = {}

M.TERMINAL = "com.superlogical.terminal"
M.HOME = os.getenv("HOME")
-- Keep in step with SOCKET_DIR in nvim/.config/nvim/lua/rex-server.lua and
-- nvim/.local/bin/nvim-unsaved
local SOCKET_DIR = M.HOME .. "/.local/state/nvim/rex"

--- Whether `path` is a file that can be read, and not a directory, which
--- opens but fails to read.
function M.is_file(path)
  local f = io.open(path)
  if not f then
    return false
  end
  local _, err = f:read(1)
  f:close()
  return err == nil
end

-- The server's PATH may lack Homebrew's directory
M.NVIM = "nvim"
for _, candidate in ipairs({ "/opt/homebrew/bin/nvim", "/usr/local/bin/nvim" }) do
  if M.is_file(candidate) then
    M.NVIM = candidate
    break
  end
end

--- The working directory of the terminal's foreground program, which relative
--- paths in and to it are relative to.
function M.program_cwd(block_id)
  local p = rex.block.call(M.TERMINAL, "process", { block_id = block_id })
  local fg = p and (p.foreground or p.child)
  return fg and fg.cwd or M.HOME
end

--- How to show an absolute path: relative to `cwd` when under it.
function M.display(path, cwd)
  if path:sub(1, #cwd + 1) == cwd .. "/" then
    return path:sub(#cwd + 2)
  end
  if path:sub(1, #M.HOME + 1) == M.HOME .. "/" then
    return "~" .. path:sub(#M.HOME + 1)
  end
  return path
end

--- The session's other terminal blocks, apart from `block_id`, as two lists:
--- those in `block_id`'s window, and those in other windows.
function M.nearby_blocks(block_id)
  local view = rex.session.view{}
  local near, far = {}, {}
  for _, window in ipairs(view and view.windows or {}) do
    local ids, here = {}, false
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.block_id == block_id then
          here = true
        elseif block.creator_name == M.TERMINAL then
          ids[#ids + 1] = block.block_id
        end
      end
    end
    for _, id in ipairs(ids) do
      table.insert(here and near or far, id)
    end
  end
  return near, far
end

--- Quote `s` as a Vim script string.
function M.vim_string(s)
  return "'" .. s:gsub("'", "''") .. "'"
end

--- Evaluate `expr` in the Neovim that listens for block `id`. Returns what it
--- printed, or nil when no editor listens there or the call fails.
function M.remote_expr(id, expr)
  local socket = SOCKET_DIR .. "/" .. id:gsub("^block:", "") .. ".sock"
  local listening = rex.exec({ "/bin/test", "-S", socket })
  if not (listening and listening.ok) then
    return nil
  end
  local r = rex.exec({ M.NVIM, "--server", socket, "--remote-expr", expr }, { timeout = 3 })
  return r and r.ok and r.stdout or nil
end

return M
