-- Rex config — https://www.superlogical.com/rex/docs/customize/config
-- Apply changes with `rex config reload` (Rex doesn't watch this file).

-- Pane resizing, mirroring Ghostty (ctrl+alt+cmd+arrows, ctrl+cmd+=).
-- Rex defaults: alt+cmd+arrows focus panes, alt+shift+cmd+arrows move panes.

-- The built-in pane.resize only moves a border between split panes, so it
-- does nothing to a floating pane. For those, resize the floating layer: the
-- direction moves its right or bottom edge, like a divider, by `amount`
-- percent of the window (see floating.lua).
local floating = require("floating")

rex.action{
  name = "resize_any_pane",
  title = "Resize Pane (Tiled or Floating)",
  args = { direction = "string", amount = "number?" },
  repeats = true,
  run = function(ctx, args)
    assert(floating.DIRECTIONS[args.direction], "direction must be left, right, up, or down")
    local amount = args.amount or 5
    local layer = floating.focused_layer(ctx.block_id)
    if layer then
      return floating.resize(layer, args.direction, amount)
    end
    rex.client.queue("pane.resize", { direction = args.direction, amount = amount })
  end,
}

for direction in pairs(floating.DIRECTIONS) do
  rex.bind("ctrl+alt+cmd+" .. direction, "resize_any_pane", { direction = direction, amount = 10 })
  rex.bind("ctrl+alt+shift+cmd+" .. direction, "resize_any_pane", { direction = direction, amount = 2 })
end

rex.bind("ctrl+cmd+=", "pane.balance")

-- alt+shift+cmd+arrows: move the focused pane beside its neighbour, or move a
-- floating pane itself
require("pane_move")

-- ctrl+cmd+c: centerpiece layout for the focused pane; again on it restores
require("layouts")

-- cmd+shift+o: pick a file the terminal's output refers to, open it in Neovim
require("file_links")

-- cmd+shift+2 (cmd+@): pick a file open in Neovim in this window, type it as @path
require("buffer_mentions")
