return {
  "nvim-neo-tree/neo-tree.nvim",
  branch = "v3.x",
  dependencies = {
    "nvim-lua/plenary.nvim",
    "nvim-tree/nvim-web-devicons",
    "MunifTanjim/nui.nvim",
    {"3rd/image.nvim", opts = {}},
    -- Enables "w" (open_with_window_picker) to choose the target split
    {"s1n7ax/nvim-window-picker", version = "2.*", opts = { hint = "floating-big-letter" }},
  },
  lazy = false,
  opts = {
    sources = { "filesystem", "buffers", "git_status", "document_symbols" },
    close_if_last_window = true,
    filesystem = {
      follow_current_file = { enabled = true },
      window = {
        mappings = {
          [","] = "toggle_node"
        }
      }
    }
  },
  keys = {
    { '<leader>tf', ':Neotree filesystem reveal left<CR>', desc = "File tree" },
  }
}
