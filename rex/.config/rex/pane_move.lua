-- Move the focused pane beside another pane, changing the split's orientation
-- as needed (e.g. turn two stacked panes into two side by side).
--
-- The built-in pane.move only swaps with an existing neighbour, so it cannot
-- change a layout's shape. This uses session.move_block instead.
--
-- Anchor choice, by what is on screen (not the split tree):
-- 1. The pane touching the focused one on the arrow's side: move past it.
-- 2. Otherwise, a touching pane on the perpendicular axis (above, then below
--    for left/right; left, then right for up/down): move to its arrow side.
-- Among several touching panes, the one sharing the longest edge wins.
--
-- A floating pane has no neighbours: it moves itself, by FLOATING_STEP percent
-- of the window, staying inside it.

local floating = require("floating")

local EPS = 1e-6
local FLOATING_STEP = 5

-- rect = {x, y, w, h}. For each direction: the move_block split and side,
-- and the fallback directions to look for a neighbour in.
local DIRECTIONS = {
  left = { split = "horizontal", side = "before", fallback = { "up", "down" } },
  right = { split = "horizontal", side = "after", fallback = { "up", "down" } },
  up = { split = "vertical", side = "before", fallback = { "left", "right" } },
  down = { split = "vertical", side = "after", fallback = { "left", "right" } },
}

local function overlap(a0, a1, b0, b1)
  return math.min(a1, b1) - math.max(a0, b0)
end

-- Length of the edge `other` shares with `r` on r's `direction` side, or 0.
local function shared_edge(r, other, direction)
  local touches
  if direction == "left" then
    touches = math.abs(other[1] + other[3] - r[1]) < EPS
  elseif direction == "right" then
    touches = math.abs(r[1] + r[3] - other[1]) < EPS
  elseif direction == "up" then
    touches = math.abs(other[2] + other[4] - r[2]) < EPS
  else
    touches = math.abs(r[2] + r[4] - other[2]) < EPS
  end
  if not touches then
    return 0
  end
  if direction == "left" or direction == "right" then
    return overlap(r[2], r[2] + r[4], other[2], other[2] + other[4])
  end
  return overlap(r[1], r[1] + r[3], other[1], other[1] + other[3])
end

-- Collect the block nodes under a layout node, in tree order.
local function leaves(node, out)
  out = out or {}
  if node.block_id then
    out[#out + 1] = node
  elseif node.split then
    leaves(node.split.before, out)
    leaves(node.split.after, out)
  end
  return out
end

-- The tiled layout's blocks, if `block_id` is tiled in it.
local function tiled_blocks(view, block_id)
  for _, window in ipairs(view.windows or {}) do
    for _, layer in ipairs(window.layers or {}) do
      if layer.kind == "tiled" and layer.layout then
        local blocks = leaves(layer.layout)
        for _, leaf in ipairs(blocks) do
          if leaf.block_id == block_id then
            return blocks, leaf.rect
          end
        end
      end
    end
  end
end

local function neighbour(blocks, block_id, rect, direction)
  local best, best_len = nil, EPS
  for _, leaf in ipairs(blocks) do
    if leaf.block_id ~= block_id then
      local len = shared_edge(rect, leaf.rect, direction)
      if len > best_len then
        best, best_len = leaf.block_id, len
      end
    end
  end
  return best
end

local function pick_anchor(blocks, block_id, rect, direction)
  local anchor = neighbour(blocks, block_id, rect, direction)
  for _, other in ipairs(DIRECTIONS[direction].fallback) do
    anchor = anchor or neighbour(blocks, block_id, rect, other)
  end
  return anchor
end

rex.action({
  name = "move_pane_beside",
  title = "Move Pane Beside Neighbour",
  description = "Move the focused pane to a side of a neighbouring pane, changing the split orientation if needed. A floating pane moves itself.",
  category = "Pane",
  keywords = "pane move layout rearrange rotate orientation",
  args = { direction = "string" },
  run = function(ctx, args)
    local dir = DIRECTIONS[args.direction]
    assert(dir, "direction must be left, right, up, or down")
    assert(ctx.block_id, "no focused pane")

    local view, err = rex.session.view({})
    assert(view, err)
    local layer = floating.find_layer(view, ctx.block_id)
    if layer then
      return floating.move(layer, args.direction, FLOATING_STEP)
    end
    local blocks, rect = tiled_blocks(view, ctx.block_id)
    if not blocks then
      return -- not found
    end
    local anchor = pick_anchor(blocks, ctx.block_id, rect, args.direction)
    if not anchor then
      return -- the only tiled pane in the tab
    end

    local ok, move_err = rex.session.move_block({
      block_id = ctx.block_id,
      anchor_block_id = anchor,
      direction = dir.split,
      side = dir.side,
    })
    assert(ok, move_err)
  end,
})

for direction in pairs(DIRECTIONS) do
  rex.bind("alt+shift+cmd+" .. direction, "move_pane_beside", { direction = direction })
end
