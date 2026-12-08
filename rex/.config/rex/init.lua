-- Rex config — https://www.superlogical.com/rex/docs/customize/config
-- Apply changes with `rex config reload` (Rex doesn't watch this file).

-- Pane resizing, mirroring Ghostty (ctrl+alt+cmd+arrows, ctrl+cmd+=).
-- Rex defaults: alt+cmd+arrows focus panes, alt+shift+cmd+arrows move panes.
local directions = { "left", "right", "up", "down" }
for _, dir in ipairs(directions) do
  rex.bind("ctrl+alt+cmd+" .. dir, "pane.resize", { direction = dir, amount = 10 })
  rex.bind("ctrl+alt+shift+cmd+" .. dir, "pane.resize", { direction = dir, amount = 2 })
end

rex.bind("ctrl+cmd+=", "pane.balance")
