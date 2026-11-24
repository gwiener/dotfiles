return {
  "obsidian-nvim/obsidian.nvim",
  version = "*", -- use latest release, remove to use latest commit
  ---@module 'obsidian'
  ---@type obsidian.config
  opts = {
    -- see https://github.com/obsidian-nvim/obsidian.nvim/blob/main/lua/obsidian/config/default.lua
    legacy_commands = false, -- this will be removed in the next major release
    workspaces = {
      {
        name = "MIND",
        path = "~/MIND/",
      },
    },
    -- Rendering is left to render-markdown.nvim, which also manages conceallevel
    ui = { enable = false },
  },
}
