return {
  "folke/which-key.nvim",
  event = "VeryLazy",
  opts = {
    preset = "modern",
    -- longer delay so it stays out of the way for fast typers (default 200)
    delay = 500,
    win = {
      border = "single",
      title = false,
    },
    icons = {
      group = "+",
      mappings = false,
    },
    show_help = false,
    show_keys = false,
    -- group labels for your existing leader keys
    spec = {
      { "g",         group = "Go to" },
      { "<leader>d", group = "Debug" },
      { "<leader>r", group = "Refactor" },
      { "<leader>f", group = "Find" },
      { "<leader>g", group = "Git" },
      { "<leader>l", group = "LSP" },
      { "<leader>t", group = "Tree" },
      { "<leader>u", group = "UI" },
      { "<leader>y", group = "Yank" },
      { "<leader>z", desc  = "Zoom in/out" }
    },
  },
  keys = {
    { "<leader>?", function() require("which-key").show({ global = false }) end, desc = "Buffer Local Keymaps" },
  },
}
