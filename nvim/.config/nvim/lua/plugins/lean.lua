-- Lean 4: language server (from the elan toolchain), infoview, unicode abbreviations.
-- lean.nvim starts leanls itself, so it must not be listed in lsp.lua.
return {
  "Julian/lean.nvim",
  event = { "BufReadPre *.lean", "BufNewFile *.lean" },
  dependencies = {
    "nvim-telescope/telescope.nvim", -- Lean-specific pickers
  },
  init = function()
    ---@type lean.Config
    vim.g.lean_config = {
      mappings = true, -- infoview and goal key bindings, under <LocalLeader> (default `\`)
    }
  end,
}
