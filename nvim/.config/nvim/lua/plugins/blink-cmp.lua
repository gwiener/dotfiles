return {
  "saghen/blink.cmp",
  version = "1.*",
  dependencies = { "rafamadriz/friendly-snippets" },
  opts = {
    -- Off inside comments and strings, and switchable per buffer
    -- (see lua/completion.lua)
    enabled = function() return require("completion").enabled() end,
    keymap = {
      preset = "none",
      ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
      ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
      ["<CR>"] = { "accept", "fallback" },
      ["<C-Space>"] = { "show", "show_documentation", "hide_documentation" },
      ["<C-e>"] = { "hide_signature", "hide", "fallback" },
      ["<C-b>"] = { "scroll_documentation_up", "fallback" },
      ["<C-f>"] = { "scroll_documentation_down", "fallback" },
      ["<C-k>"] = { "show_signature", "hide_signature", "fallback" },
    },
    cmdline = {
      keymap = {
        ["<Right>"] = { "accept", "fallback" },
        ["<Tab>"] = { "select_next", "fallback" },
        ["<S-Tab>"] = { "select_prev", "fallback" },
      },
    },
    appearance = {
      nerd_font_variant = "mono",
    },
    completion = {
      documentation = {
        auto_show = true,
        auto_show_delay_ms = 200,
      },
      list = {
        selection = {
          preselect = true,
          auto_insert = false,
        },
      },
    },
    sources = {
      default = { "lsp", "snippets", "path", "buffer" },
      per_filetype = {
        -- "lsp" carries obsidian.nvim's in-process note/tag/link completion
        markdown = { "lsp", "buffer" },
        text = { "buffer" },
        gitcommit = { "buffer" },
        task = { "buffer" }
      }
    },
    signature = {
      enabled = true,
    },
  },
  opts_extend = { "sources.default" },
}
