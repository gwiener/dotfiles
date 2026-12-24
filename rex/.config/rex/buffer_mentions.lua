-- Buffer mention picker: lists the files open in Neovim in the other panes of
-- the focused window, in the command palette, and types the chosen one into
-- the focused terminal as an `@` file mention, such as Claude Code takes.
--
-- Paths are relative to the working directory of the focused pane's program,
-- or start with `~/` when outside it. Each editor's visible buffer comes first,
-- then the rest, most recently used first.

local panes = require("nvim_panes")

local EXPR = "v:lua.require'rex-server'.buffers()"

--- The files open in Neovim in the panes of `block_id`'s window, without
--- repeats, as absolute paths.
local function open_buffers(block_id)
  local paths, seen = {}, {}
  for _, id in ipairs((panes.nearby_blocks(block_id))) do
    local out = panes.remote_expr(id, EXPR)
    for _, path in ipairs(out and rex.json.decode(out) or {}) do
      if not seen[path] then
        seen[path] = true
        paths[#paths + 1] = path
      end
    end
  end
  return paths
end

rex.action{
  name = "mention_nvim_buffer",
  title = "Mention Neovim Buffer",
  description = "Pick a file open in Neovim in this window and type it here as an @ mention.",
  keywords = "mention buffer file neovim nvim editor claude insert at @",
  run = function(ctx)
    local paths = open_buffers(ctx.block_id)
    if #paths == 0 then
      error("No Neovim buffers in this window")
    end
    local cwd = panes.program_cwd(ctx.block_id)
    local items = {}
    for i, path in ipairs(paths) do
      -- The name first, since the palette cuts long rows short at the end
      local dir, name = panes.display(path, cwd):match("^(.*)/([^/]*)$")
      items[i] = { id = tostring(i), title = name or panes.display(path, cwd),
        subtitle = dir, icon = "document" }
    end
    local choice = rex.ui.pick{ title = "Mention in terminal", items = items }
    local path = choice and paths[tonumber(choice)]
    if not path then
      return
    end
    local _, err = rex.block.call(panes.TERMINAL, "write",
      { block_id = ctx.block_id, data = "@" .. panes.display(path, cwd) .. " " })
    assert(not err, err)
  end,
}

-- cmd+shift+2 is cmd+@ on a US layout
rex.bind("cmd+shift+2", "mention_nvim_buffer")
