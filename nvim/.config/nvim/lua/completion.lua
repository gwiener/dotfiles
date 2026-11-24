-- Auto-completion switching. Three states, per buffer or globally:
--   "auto" (the default) - completion runs, except inside comments and strings
--   "on"                 - completion runs everywhere, comments and strings too
--   "off"                - completion never pops up
--
-- The state is kept in vim.b.completion / vim.g.completion, the variables
-- blink.cmp reads on its own (false = off, true = on, unset = auto), so the
-- setting means the same thing to anything else that honours them.
-- blink.cmp routes its `enabled` hook here (see lua/plugins/blink-cmp.lua);
-- returning "force" tells it to skip its own reasons for staying quiet.

local M = {}

local STATES = { "auto", "on", "off" }

local function value_of(state)
  if state == "on" then return true end
  if state == "off" then return false end
  return nil -- "auto": leave the variable unset
end

local function state_of(value)
  if value == nil then return nil end
  return value and "on" or "off"
end

--- The state in effect for the current buffer.
--- @return string
function M.state()
  return state_of(vim.b.completion) or state_of(vim.g.completion) or "auto"
end

--- @param state string one of "auto", "on", "off"
--- @param global boolean|nil set the default for every buffer instead of this one
function M.set(state, global)
  assert(vim.tbl_contains(STATES, state), "unknown completion state: " .. state)
  if global then
    vim.g.completion = value_of(state)
    -- Otherwise a buffer-local setting would keep shadowing the new default
    -- in the one buffer the change was asked for.
    vim.b.completion = nil
  else
    vim.b.completion = value_of(state)
  end
  -- blink only re-checks on the next keystroke, so close a menu already open.
  local ok, blink = pcall(require, "blink.cmp")
  if ok and blink.is_visible() then blink.hide() end
  vim.notify("Completion: " .. M.state() .. (global and " (global)" or ""))
end

--- Flip between "off" and "auto", from whichever state is in effect.
--- @param global boolean|nil
function M.toggle(global)
  M.set(M.state() == "off" and "auto" or "off", global)
end

--- Is the cursor sitting in a comment or a string literal?
--- @return boolean|nil -- nil when treesitter cannot answer for this buffer
local function in_treesitter_prose()
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  -- In insert mode the cursor sits one column past the character just typed,
  -- which lands outside the node being typed into.
  local ok, node = pcall(vim.treesitter.get_node, {
    pos = { row - 1, math.max(col - 1, 0) },
    -- Descend into injected languages, so a comment inside an embedded block
    -- counts as one, and embedded code inside a string does not.
    ignore_injections = false,
  })
  if not ok or node == nil then return nil end
  -- Grammars name these their own way ("line_comment", "string_content",
  -- "raw_string_literal", ...), so match the substring rather than list them.
  local kind = node:type()
  return kind:find("comment", 1, true) ~= nil or kind:find("string", 1, true) ~= nil
end

--- The same question for buffers with no treesitter parser.
local function in_syntax_prose()
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  for _, id in ipairs(vim.fn.synstack(row, math.max(col, 1))) do
    local group = vim.fn.synIDattr(vim.fn.synIDtrans(id), "name")
    if group == "Comment" or group == "String" then return true end
  end
  return false
end

--- blink.cmp's `enabled` hook, called on every keystroke.
--- @return boolean|string
function M.enabled()
  local state = M.state()
  if state ~= "auto" then return state == "on" and "force" or false end
  local prose = in_treesitter_prose()
  if prose == nil then prose = in_syntax_prose() end
  return not prose
end

vim.api.nvim_create_user_command("Completion", function(args)
  if args.args == "" then
    M.toggle(args.bang)
  else
    -- M.set rejects anything but a known state; report that as a message
    -- rather than as a traceback.
    local ok, err = pcall(M.set, args.args, args.bang)
    if not ok then vim.notify(tostring(err), vim.log.levels.ERROR) end
  end
end, {
  nargs = "?",
  bang = true,
  complete = function() return STATES end,
  desc = "Completion auto|on|off - no argument toggles, ! applies to every buffer",
})

-- Normal mode for discoverability (which-key lists it under the UI group),
-- Alt-c to reach for mid-sentence without leaving insert mode.
local function toggle() M.toggle() end
vim.keymap.set("n", "<leader>uc", toggle, { desc = "Toggle completion" })
vim.keymap.set({ "n", "i" }, "<M-c>", toggle, { desc = "Toggle completion" })

return M
