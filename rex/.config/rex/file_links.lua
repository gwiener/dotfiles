-- File link picker: lists the files that the focused terminal's recent output
-- refers to, such as the `path:line` links Claude Code prints, in the command
-- palette, newest first, and opens the chosen one in Neovim at its line.
--
-- Neovim in a Rex pane listens on a socket named after the pane (see
-- nvim_panes.lua). The file opens in such an editor in the same window, or
-- else in another window of the session, which then gets focus. With none
-- running, Neovim opens in a new split beside the terminal.

local panes = require("nvim_panes")

local M = {}

local TERMINAL = panes.TERMINAL
local HOME = panes.HOME
local is_file = panes.is_file
local display = panes.display
-- How much of the end of the output to scan
local TAIL_BYTES = 256 * 1024
-- The most rows the command palette's list takes
local MAX_ITEMS = 2000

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

--- Open `ref` in a Neovim running in another pane of the session, those in
--- `block_id`'s window first, and focus that pane. Returns whether one took it.
function M.open_in_running(ref, block_id)
  local expr = string.format("v:lua.require'rex-server'.open(%s, %d, %d)",
    panes.vim_string(ref.path), ref.line, ref.col)
  local near, far = panes.nearby_blocks(block_id)
  for _, id in ipairs(far) do
    near[#near + 1] = id
  end
  for _, id in ipairs(near) do
    if panes.remote_expr(id, expr) then
      rex.session.focus_block{ block_id = id }
      return true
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
    local cwd = panes.program_cwd(ctx.block_id)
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
