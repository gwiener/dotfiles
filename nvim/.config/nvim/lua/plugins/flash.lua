return {
  "folke/flash.nvim",
  event = "VeryLazy",
  opts = {
    search = { case_sensitive = false },
  },
  keys = {
    { "s", mode = { "n", "x", "o" }, function() require("flash").jump() end, desc = "Flash" },
    -- `S` is deliberately not mapped in visual mode: it belongs to nvim-surround there.
    { "S", mode = { "n", "o" }, function() require("flash").treesitter() end, desc = "Flash Treesitter" },
    { "R", mode = { "o", "x" }, function() require("flash").treesitter_search() end, desc = "Flash Treesitter Search" },
  },
}
