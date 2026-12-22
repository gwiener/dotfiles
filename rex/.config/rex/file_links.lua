-- File link picker: lists the files that the focused terminal's recent output
-- refers to, such as the `path:line` links Claude Code prints, in the command
-- palette, newest first, and opens the chosen one in Neovim at its line.
--
-- Neovim in a Rex pane listens on a socket named after the pane
-- (nvim/.config/nvim/lua/rex-server.lua). The file opens in such an editor in
-- the same window, or else in another window of the session, which then gets
-- focus. With none running, Neovim opens in a new split beside the terminal.

local M = {}

local TERMINAL = "com.superlogical.terminal"
local HOME = os.getenv("HOME")
-- Keep in step with SOCKET_DIR in nvim/.config/nvim/lua/rex-server.lua
local SOCKET_DIR = HOME .. "/.local/state/nvim/rex"
-- How much of the end of the output to scan
local TAIL_BYTES = 256 * 1024
-- The most rows the command palette's list takes
local MAX_ITEMS = 2000
--- Whether `path` is a file that can be read, and not a directory, which
--- opens but fails to read.
local function is_file(path)
  local f = io.open(path)
  if not f then
    return false
  end
  local _, err = f:read(1)
  f:close()
  return err == nil
end

-- The server's PATH may lack Homebrew's directory
local NVIM = "nvim"
for _, candidate in ipairs({ "/opt/homebrew/bin/nvim", "/usr/local/bin/nvim" }) do
  if is_file(candidate) then
    NVIM = candidate
    break
  end
end

--- The last TAIL_BYTES of a terminal's screen and scrollback, as plain text
--- with wrapped lines joined.
local function read_output(block_id)
  local r, err = rex.block.call(TERMINAL, "format",
    { block_id = block_id, unwrap = true, trim = true, max_bytes = TAIL_BYTES })
  if not r then
    return nil, err
  end
  if not r.id then
    return r.content
  end
  local offset = math.max(0, (r.total or 0) - TAIL_BYTES)
  local parts = {}
  repeat
    local b, berr = rex.block.call(TERMINAL, "blob_read",
      { block_id = block_id, id = r.id, offset = offset, max_bytes = TAIL_BYTES })
    if not b then
      return nil, berr
    end
    parts[#parts + 1] = b.data
    offset = offset + #b.data
  until b.eof or #b.data == 0
  -- The first line likely starts partway through
  return (table.concat(parts):gsub("^[^\n]*\n", ""))
end

--- The working directory of the terminal's foreground program, which relative
--- paths in its output are relative to.
local function program_cwd(block_id)
  local p = rex.block.call(TERMINAL, "process", { block_id = block_id })
  local fg = p and (p.foreground or p.child)
  return fg and fg.cwd or HOME
end

--- Split a token such as `src/a.py:12:5`, `a.py:12-20` or `a.md#L12` into a
--- path, a line and a column. Line and column are 0 when absent.
local function split_location(token)
  local path, line, col = token:match("^(.-):(%d+):(%d+)$")
  if not path then
    path, line = token:match("^(.-):(%d+)%-%d+$")
  end
  if not path then
    path, line = token:match("^(.-):(%d+)$")
  end
  if not path then
    path, line = token:match("^(.-)#L(%d+)")
  end
  return path or token, tonumber(line) or 0, tonumber(col) or 0
end

--- Resolve a path as written in the output against `cwd`; nil for what isn't
--- a path to something that exists.
local function resolve(path, cwd)
  path = path:gsub("^file://", "")
  if path:find("^%a[%w+.-]*://") or not path:find("[/.]") or not path:find("%w") then
    return nil
  end
  if path:sub(1, 2) == "~/" then
    path = HOME .. path:sub(2)
  elseif path:sub(1, 1) ~= "/" then
    path = cwd .. "/" .. path
  end
  path = path:gsub("/%./", "/"):gsub("/+$", "")
  return is_file(path) and path or nil
end

--- How to show an absolute path: relative to `cwd` when under it.
local function display(path, cwd)
  if path:sub(1, #cwd + 1) == cwd .. "/" then
    return path:sub(#cwd + 2)
  end
  if path:sub(1, #HOME + 1) == HOME .. "/" then
    return "~" .. path:sub(#HOME + 1)
  end
  return path
end

--- The file references in `text`, newest first and without repeats, each as
--- { path = absolute path, line =, col = }.
function M.find_refs(text, cwd)
  local found = {}
  for token in text:gmatch("[^%s%(%)%[%]{}<>\"'`,|]+") do
    -- Punctuation that ends a sentence, or a colon before a line number
    local path, line, col = split_location((token:gsub("[.,;:!?]+$", "")))
    path = resolve(path, cwd)
    if path then
      found[#found + 1] = { path = path, line = line, col = col }
    end
  end
  local refs, seen = {}, {}
  for i = #found, 1, -1 do
    local ref = found[i]
    local key = ref.path .. ":" .. ref.line .. ":" .. ref.col
    if not seen[key] then
      seen[key] = true
      refs[#refs + 1] = ref
    end
  end
  return refs
end

--- The session's blocks, those in `block_id`'s window first, leaving out
--- `block_id` itself.
local function nearby_blocks(block_id)
  local view = rex.session.view{}
  local near, far = {}, {}
  for _, window in ipairs(view and view.windows or {}) do
    local ids, here = {}, false
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.block_id == block_id then
          here = true
        elseif block.creator_name == TERMINAL then
          ids[#ids + 1] = block.block_id
        end
      end
    end
    for _, id in ipairs(ids) do
      table.insert(here and near or far, id)
    end
  end
  for _, id in ipairs(far) do
    near[#near + 1] = id
  end
  return near
end

local function vim_string(s)
  return "'" .. s:gsub("'", "''") .. "'"
end

--- Open `ref` in a Neovim running in another pane of the session, and focus
--- that pane. Returns whether one took it.
function M.open_in_running(ref, block_id)
  local expr = string.format("v:lua.require'rex-server'.open(%s, %d, %d)",
    vim_string(ref.path), ref.line, ref.col)
  for _, id in ipairs(nearby_blocks(block_id)) do
    local socket = SOCKET_DIR .. "/" .. id:gsub("^block:", "") .. ".sock"
    local listening = rex.exec({ "/bin/test", "-S", socket })
    if listening and listening.ok then
      local r = rex.exec({ NVIM, "--server", socket, "--remote-expr", expr }, { timeout = 3 })
      if r and r.ok then
        rex.session.focus_block{ block_id = id }
        return true
      end
    end
  end
  return false
end

--- Open `ref` in a new Neovim in a split beside `block_id`.
function M.open_in_split(ref, block_id, cwd)
  local command = { "nvim" }
  if ref.line > 0 then
    command[#command + 1] = string.format("+call cursor(%d, %d)", ref.line, math.max(ref.col, 1))
  end
  command[#command + 1] = "--"
  command[#command + 1] = ref.path
  return rex.session.new_split{
    anchor_id = block_id,
    direction = "horizontal",
    side = "after",
    focus = true,
    layout = rex.layout.block{
      flavor = "com.superlogical.terminal.shell",
      options = { command = command, cwd = cwd },
    },
  }
end

rex.action{
  name = "open_file_ref",
  title = "Open File Reference in Neovim",
  description = "Pick a file the terminal's output refers to and open it in Neovim at its line.",
  keywords = "link path file line neovim nvim editor claude open jump",
  run = function(ctx)
    local text, err = read_output(ctx.block_id)
    assert(text, err)
    local cwd = program_cwd(ctx.block_id)
    local refs = M.find_refs(text, cwd)
    if #refs == 0 then
      error("No file references in this pane's output")
    end
    local items = {}
    for i, ref in ipairs(refs) do
      if i > MAX_ITEMS then
        break
      end
      local location = ref.line > 0 and (":" .. ref.line) or ""
      if ref.col > 0 then
        location = location .. ":" .. ref.col
      end
      items[i] = { id = tostring(i), title = display(ref.path, cwd) .. location, icon = "document" }
    end
    local choice = rex.ui.pick{ title = "Open in Neovim", items = items }
    local ref = choice and refs[tonumber(choice)]
    if not ref then
      return
    end
    if not M.open_in_running(ref, ctx.block_id) then
      local _, serr = M.open_in_split(ref, ctx.block_id, cwd)
      assert(not serr, serr)
    end
  end,
}

rex.bind("cmd+shift+o", "open_file_ref")

return M
