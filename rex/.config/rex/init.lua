-- Rex config — https://www.superlogical.com/rex/docs/customize/config
-- Apply changes with `rex config reload` (Rex doesn't watch this file).

-- Pane resizing, mirroring Ghostty (ctrl+alt+cmd+arrows, ctrl+cmd+=).
-- Rex defaults: alt+cmd+arrows focus panes, alt+shift+cmd+arrows move panes.

-- The built-in pane.resize only moves a border between split panes, so it
-- does nothing to a floating pane. For those, resize the floating layer: the
-- direction moves its right or bottom edge, like a divider, by `amount`
-- percent of the window. The layer is kept inside the window.

-- direction -> bounds index of the size to change ([x, y, w, h]), and sign
local EDGES = {
  right = { 3, 1 },
  left = { 3, -1 },
  down = { 4, 1 },
  up = { 4, -1 },
}
local MIN_SIZE = 0.1

local function find_layer(view, block_id)
  for _, window in ipairs(view.windows or {}) do
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.block_id == block_id then
          return layer
        end
      end
    end
  end
end

local function resize_floating(layer, direction, amount)
  local bounds = layer.bounds
  local size_i, sign = EDGES[direction][1], EDGES[direction][2]
  local pos_i = size_i - 2 -- x for w, y for h
  local size = math.max(MIN_SIZE, math.min(1, bounds[size_i] + sign * amount / 100))
  bounds[pos_i] = math.max(0, math.min(bounds[pos_i], 1 - size))
  bounds[size_i] = size
  return rex.session.resize_layer{ layer_id = layer.layer_id, bounds = bounds }
end

rex.action{
  name = "resize_any_pane",
  title = "Resize Pane (Tiled or Floating)",
  args = { direction = "string", amount = "number?" },
  repeats = true,
  run = function(ctx, args)
    assert(EDGES[args.direction], "direction must be left, right, up, or down")
    local amount = args.amount or 5
    local view = rex.session.view{}
    local layer = view and find_layer(view, ctx.block_id)
    if layer and layer.kind == "floating" then
      return resize_floating(layer, args.direction, amount)
    end
    rex.client.queue("pane.resize", { direction = args.direction, amount = amount })
  end,
}

for direction in pairs(EDGES) do
  rex.bind("ctrl+alt+cmd+" .. direction, "resize_any_pane", { direction = direction, amount = 10 })
  rex.bind("ctrl+alt+shift+cmd+" .. direction, "resize_any_pane", { direction = direction, amount = 2 })
end

rex.bind("ctrl+cmd+=", "pane.balance")

-- alt+shift+cmd+arrows: move the focused pane beside its neighbour
require("pane_move")

-- cmd+shift+o: pick a file the terminal's output refers to, open it in Neovim
require("file_links")

-- cmd+shift+2 (cmd+@): pick a file open in Neovim in this window, type it as @path
require("buffer_mentions")
