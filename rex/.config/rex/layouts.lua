-- Tab layouts: rearrange a tab's tiled panes into a preset shape, and restore
-- the shape they had before.
--
-- ctrl+cmd+c: centerpiece. The focused pane takes a full-height centre column
-- (CENTER_WIDTH of the tab); the others stack evenly in left and right columns,
-- each on the side it sat on before. A side left empty gets a new shell (a
-- filler). Pressing it on another pane re-centres on that pane; pressing it on
-- the centre pane restores the layout from before the first centerpiece, and
-- closes fillers still idle at a shell prompt. layout_restore does the same
-- from the palette.
--
-- Rex has no call that sets a whole layout, so `apply` rebuilds one from a tree
-- in session.view's shape: {split = {direction, ratio, before, after}} or
-- {block_id = ...}. It takes every pane but the tree's first out of the window,
-- then puts the rest back top-down with session.move_block. At each split the
-- first pane of each side fills that whole side, so splitting the pane splits
-- the side. It then sets each split's ratio. Turn off the app's Autobalance
-- Splits setting, or it evens the ratios out again shortly after.
--
-- Floating panes are left alone, but a focused floating pane is tiled in as
-- the centre. Saved layouts live in memory: a config reload forgets them.

local panes = require("nvim_panes")

local M = {}

local SHELL = "com.superlogical.terminal.shell"
local SHELLS = { zsh = true, bash = true, fish = true, sh = true }
local CENTER_WIDTH = 0.6

-- window_id -> { tree = the layout before centerpiece, focused = the centre
-- pane, fillers = set of filler block ids }
local saved = {}

---------------------------------------------------------------------------
-- Layout trees
---------------------------------------------------------------------------

--- The block nodes under a layout node, in tree order.
function M.leaves(node, out)
  out = out or {}
  if node.block_id then
    out[#out + 1] = node
  elseif node.split then
    M.leaves(node.split.before, out)
    M.leaves(node.split.after, out)
  end
  return out
end

--- The window holding `block_id`, in any layer.
function M.find_window(view, block_id)
  for _, window in ipairs(view.windows or {}) do
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.block_id == block_id then
          return window
        end
      end
    end
  end
end

--- The root node of a window's tiled layout, or nil.
function M.tiled_layout(window)
  for _, layer in ipairs(window.layers or {}) do
    if layer.kind == "tiled" and layer.layout then
      return layer.layout
    end
  end
end

--- The block nodes of the tiled layout and `block_id`'s rect, if `block_id`
--- is tiled.
function M.tiled_blocks(view, block_id)
  local window = M.find_window(view, block_id)
  local layout = window and M.tiled_layout(window)
  if not layout then
    return
  end
  local blocks = M.leaves(layout)
  for _, leaf in ipairs(blocks) do
    if leaf.block_id == block_id then
      return blocks, leaf.rect
    end
  end
end

local function leaf(block_id)
  return { block_id = block_id }
end

local function split(direction, ratio, before, after)
  return { split = { direction = direction, ratio = ratio, before = before, after = after } }
end

--- Equal-height stack of `ids`, top to bottom: b1 / (b2 / (b3 ...)).
local function column(ids, i)
  i = i or 1
  if i == #ids then
    return leaf(ids[i])
  end
  local rest = column(ids, i + 1)
  return split("vertical", 1 / (#ids - i + 1), leaf(ids[i]), rest)
end

--- `node` without the leaves outside the set `keep`; nil when none is left.
local function prune(node, keep)
  if node.block_id then
    return keep[node.block_id] and node or nil
  end
  local s = node.split
  local before = prune(s.before, keep)
  local after = prune(s.after, keep)
  if before and after then
    return split(s.direction, s.ratio, before, after)
  end
  return before or after
end

local function first_leaf(node)
  while node.split do
    node = node.split.before
  end
  return node.block_id
end

--- The block at the right or bottom edge of `node`, whichever its parent
--- split divides along: always taking the after side stays on both.
local function last_leaf(node)
  while node.split do
    node = node.split.after
  end
  return node.block_id
end

---------------------------------------------------------------------------
-- Applying a tree
---------------------------------------------------------------------------

-- Put each split's after-side beside its before-side, top-down. Marks the
-- blocks it places in `placed`.
local function place(node, placed)
  if not node.split then
    return
  end
  local s = node.split
  local block_id = first_leaf(s.after)
  local ok, err = rex.session.move_block({
    block_id = block_id,
    anchor_block_id = first_leaf(s.before),
    direction = s.direction,
    side = "after",
    ratio = s.ratio,
  })
  assert(ok, err)
  placed[block_id] = true
  place(s.before, placed)
  place(s.after, placed)
end

-- Set every split's ratio by moving the border between the blocks on either
-- side of it.
local function set_ratios(node, session_id)
  if not node.split then
    return
  end
  local s = node.split
  local ok, err = rex.session.resize_pane({
    session_id = session_id,
    direction = s.direction,
    before_block_id = last_leaf(s.before),
    after_block_id = first_leaf(s.after),
    ratio = s.ratio,
  })
  assert(ok, err)
  set_ratios(s.before, session_id)
  set_ratios(s.after, session_id)
end

--- Rebuild the tiled panes `current` (block ids, all in one window) into
--- `tree`. Tree blocks outside `current`, such as new or floating ones, join
--- the window. If a step fails, the panes taken out go back beside the root.
function M.apply(tree, current)
  local root = first_leaf(tree)
  local root_in_window = false
  for _, id in ipairs(current) do
    root_in_window = root_in_window or id == root
  end
  if not root_in_window then
    local ok, err = rex.session.move_block({ block_id = root, anchor_block_id = current[1] })
    assert(ok, err)
  end

  local detached = {}
  for _, id in ipairs(current) do
    if id ~= root then
      local ok, err = rex.session.detach_block({ block_id = id })
      assert(ok, err)
      detached[#detached + 1] = id
    end
  end

  local placed = {}
  local ok, err = pcall(place, tree, placed)
  if not ok then
    for _, id in ipairs(detached) do
      if not placed[id] then
        rex.session.move_block({ block_id = id, anchor_block_id = root })
      end
    end
    error(err, 0)
  end
  -- move_block's ratios hold in tabs out of view; the app may rebalance the
  -- one it shows, unless Autobalance Splits is off.
  local session_id = rex.session.view({}).session_id
  set_ratios(tree, session_id)
end

---------------------------------------------------------------------------
-- Centerpiece
---------------------------------------------------------------------------

local function center_x(rect)
  return rect[1] + rect[3] / 2
end

local function by_position(a, b)
  if a.rect[2] ~= b.rect[2] then
    return a.rect[2] < b.rect[2]
  end
  return a.rect[1] < b.rect[1]
end

local function ids_of(nodes)
  local ids = {}
  for i, node in ipairs(nodes) do
    ids[i] = node.block_id
  end
  return ids
end

--- Split the block nodes `others` into left and right columns by where they
--- sit relative to x = `mid`, evened out to within one pane. Panes straight
--- above or below the centre go to the shorter side. Returns two id lists,
--- each top to bottom.
local function side_columns(others, mid)
  table.sort(others, function(a, b)
    return center_x(a.rect) < center_x(b.rect)
  end)
  local left, right, middle = {}, {}, {}
  for _, node in ipairs(others) do
    local x = center_x(node.rect)
    if math.abs(x - mid) < 1e-6 then
      middle[#middle + 1] = node
    elseif x < mid then
      left[#left + 1] = node
    else
      right[#right + 1] = node
    end
  end
  for _, node in ipairs(middle) do
    local shorter = #left <= #right and left or right
    shorter[#shorter + 1] = node
  end
  -- Move the panes nearest the centre across until the sides are even.
  while #left > #right + 1 do
    table.insert(right, 1, table.remove(left))
  end
  while #right > #left + 1 do
    left[#left + 1] = table.remove(right, 1)
  end
  table.sort(left, by_position)
  table.sort(right, by_position)
  return ids_of(left), ids_of(right)
end

local function new_filler(cwd)
  local result, err = rex.session.new_block({ flavor = SHELL, options = { cwd = cwd } })
  assert(result and result.block_id, err)
  return result.block_id
end

--- Close `block_id` unless it is the last block in its window. Returns
--- whether it closed. Takes the session from `view`: in an init.lua action,
--- rex.session_id isn't the session the action runs in.
local function close_block(view, block_id)
  local args = { session_id = view.session_id, block_id = block_id, keep_last = true }
  local ok, result = pcall(rex.call, "block.close", args)
  return ok and result ~= nil
end

--- The bounds of the floating layer holding `block_id` in `window`, or nil.
local function floating_bounds(window, block_id)
  for _, layer in ipairs(window.layers or {}) do
    for _, block in ipairs(layer.blocks or {}) do
      if block.block_id == block_id and layer.kind == "floating" then
        return layer.bounds
      end
    end
  end
end

local function centerpiece(view, block_id, window, state)
  local bounds = floating_bounds(window, block_id)
  local layout = M.tiled_layout(window)
  assert(layout, "This tab has no tiled panes")
  local current, others = {}, {}
  -- A floating centre pane counts as sitting in the middle.
  local mid = 0.5
  for _, node in ipairs(M.leaves(layout)) do
    current[#current + 1] = node.block_id
    if node.block_id == block_id then
      mid = center_x(node.rect)
    else
      others[#others + 1] = node
    end
  end

  local left, right = side_columns(others, mid)
  local new_fillers = {}
  local cwd = panes.program_cwd(block_id)
  for _, col in ipairs({ left, right }) do
    if #col == 0 then
      col[1] = new_filler(cwd)
      new_fillers[#new_fillers + 1] = col[1]
    end
  end

  local side_width = (1 - CENTER_WIDTH) / 2
  local center_ratio = CENTER_WIDTH / (CENTER_WIDTH + side_width)
  local center_and_right = split("horizontal", center_ratio, leaf(block_id), column(right))
  local tree = split("horizontal", side_width, column(left), center_and_right)

  local ok, err = pcall(M.apply, tree, current)
  if not ok then
    for _, id in ipairs(new_fillers) do
      close_block(view, id)
    end
    error(err, 0)
  end

  -- Re-centring keeps the layout saved the first time, and its fillers.
  state = state or { tree = layout, fillers = {}, floating = {} }
  state.focused = block_id
  for _, id in ipairs(new_fillers) do
    state.fillers[id] = true
  end
  state.floating[block_id] = state.floating[block_id] or bounds
  saved[window.window_id] = state
  rex.session.focus_block({ block_id = block_id })
end

---------------------------------------------------------------------------
-- Restore
---------------------------------------------------------------------------

--- Whether the terminal `block_id` sits at a shell prompt, running nothing.
local function is_idle(block_id)
  local p = rex.block.call(panes.TERMINAL, "process", { block_id = block_id })
  local fg = p and p.foreground
  return fg ~= nil and SHELLS[fg.name] == true
end

local function restore(view, window, state)
  saved[window.window_id] = nil

  -- Centre panes that were floating float again where they were.
  local tiled = {}
  for _, node in ipairs(M.leaves(M.tiled_layout(window) or {})) do
    tiled[node.block_id] = true
  end
  for id, bounds in pairs(state.floating) do
    if tiled[id] then
      local ok, err = rex.session.float_block({ block_id = id, bounds = bounds })
      assert(ok, err)
      view = rex.session.view({})
      for _, fresh in ipairs(view.windows or {}) do
        window = fresh.window_id == window.window_id and fresh or window
      end
    end
  end
  local layout = M.tiled_layout(window)
  if not layout then
    return
  end

  -- A filler that won't close, such as the window's last block, stays.
  local current, keep = {}, {}
  for _, node in ipairs(M.leaves(layout)) do
    local id = node.block_id
    local closed = state.fillers[id] and is_idle(id) and close_block(view, id)
    if not closed then
      current[#current + 1] = id
      keep[id] = true
    end
  end

  -- Panes opened since go in their own column on the right.
  local old = {}
  for _, node in ipairs(M.leaves(state.tree)) do
    old[node.block_id] = true
  end
  local extras = {}
  for _, id in ipairs(current) do
    if not old[id] then
      extras[#extras + 1] = id
    end
  end
  local tree = prune(state.tree, keep)
  if #extras > 0 then
    local extra_column = column(extras)
    local old_share = 1 - #extras / #current
    tree = tree and split("horizontal", old_share, tree, extra_column) or extra_column
  end

  M.apply(tree, current)
  if keep[state.focused] then
    rex.session.focus_block({ block_id = state.focused })
  end
end

---------------------------------------------------------------------------
-- Actions
---------------------------------------------------------------------------

local function focused_window(ctx)
  assert(ctx.block_id, "no focused pane")
  local view, err = rex.session.view({})
  assert(view, err)
  local window = M.find_window(view, ctx.block_id)
  assert(window, "focused pane not found")
  -- A zoomed tab would hide the new layout.
  rex.session.zoom_block({ block_id = ctx.block_id, zoom = false })
  return view, window
end

rex.action({
  name = "layout_centerpiece",
  title = "Layout: Centerpiece",
  description = "Put the focused pane in a full-height centre column, the other panes in columns beside it. On the centre pane, restore the previous layout.",
  category = "Layout",
  keywords = "layout center centre centerpiece focus columns arrange restore toggle",
  run = function(ctx)
    local view, window = focused_window(ctx)
    local state = saved[window.window_id]
    if state and state.focused == ctx.block_id then
      return restore(view, window, state)
    end
    centerpiece(view, ctx.block_id, window, state)
  end,
})

rex.action({
  name = "layout_restore",
  title = "Layout: Restore",
  description = "Restore the tab's layout from before its centerpiece, closing idle filler panes.",
  category = "Layout",
  keywords = "layout restore undo revert centerpiece",
  run = function(ctx)
    local view, window = focused_window(ctx)
    local state = saved[window.window_id]
    assert(state, "No saved layout for this tab")
    restore(view, window, state)
  end,
})

rex.bind("ctrl+cmd+c", "layout_centerpiece")

return M
