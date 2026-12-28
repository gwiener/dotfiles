-- Helpers for floating panes, shared by init.lua (resize_any_pane) and
-- pane_move.lua (move_pane_beside). A floating pane sits in a floating layer,
-- whose bounds {x, y, w, h} are fractions of the window; the built-in
-- pane.resize and pane.move act only on tiled panes.

local M = {}

local MIN_SIZE = 0.1

-- direction -> bounds index of the coordinate it changes (x or y), and sign
local AXES = {
  right = { 1, 1 },
  left = { 1, -1 },
  down = { 2, 1 },
  up = { 2, -1 },
}

--- The floating layer holding `block_id`, or nil when the block is tiled or
--- not found.
function M.find_layer(view, block_id)
  for _, window in ipairs(view.windows or {}) do
    for _, layer in ipairs(window.layers or {}) do
      for _, block in ipairs(layer.blocks or {}) do
        if block.block_id == block_id then
          return layer.kind == "floating" and layer or nil
        end
      end
    end
  end
end

--- The floating layer of the focused block `block_id`, or nil.
function M.focused_layer(block_id)
  local view = rex.session.view{}
  return view and block_id and M.find_layer(view, block_id)
end

-- Keep the layer's position inside the window and apply its bounds.
local function apply(layer, bounds)
  for pos_i = 1, 2 do
    bounds[pos_i] = math.max(0, math.min(bounds[pos_i], 1 - bounds[pos_i + 2]))
  end
  return rex.session.resize_layer{ layer_id = layer.layer_id, bounds = bounds }
end

--- Resize `layer`: `direction` moves its right or bottom edge, like a
--- divider, by `amount` percent of the window.
function M.resize(layer, direction, amount)
  local pos_i, sign = AXES[direction][1], AXES[direction][2]
  local bounds = layer.bounds
  bounds[pos_i + 2] = math.max(MIN_SIZE, math.min(1, bounds[pos_i + 2] + sign * amount / 100))
  return apply(layer, bounds)
end

--- Move `layer` towards `direction` by `amount` percent of the window.
function M.move(layer, direction, amount)
  local pos_i, sign = AXES[direction][1], AXES[direction][2]
  local bounds = layer.bounds
  bounds[pos_i] = bounds[pos_i] + sign * amount / 100
  return apply(layer, bounds)
end

M.DIRECTIONS = AXES

return M
