-- Rendered Markdown in normal mode; raw text on the cursor line and in insert mode.
-- obsidian.nvim's own UI is disabled (see obsidian.lua) so the two don't draw twice.

-- Alternate checkbox states, following the Minimal theme's set
-- (https://minimal.guide/checklists). Icons are Nerd Font (nf-md-*).
local checkbox_states = {
  -- raw, name, icon, highlight
  { "/", "incomplete",  "󰡖 ", "RenderMarkdownWarn" },
  { "-", "canceled",    "󰅘 ", "RenderMarkdownUnchecked" },
  { ">", "forwarded",   "󰜶 ", "RenderMarkdownInfo" },
  { "<", "scheduling",  "󰃰 ", "RenderMarkdownInfo" },
  { "?", "question",    "󰞋 ", "RenderMarkdownWarn" },
  { "!", "important",   "󰀧 ", "RenderMarkdownError" },
  { "*", "star",        "󰓎 ", "RenderMarkdownWarn" },
  { '"', "quote",       "󰉾 ", "RenderMarkdownQuote" },
  { "l", "location",    "󰍎 ", "RenderMarkdownError" },
  { "b", "bookmark",    "󰃀 ", "RenderMarkdownWarn" },
  { "i", "information", "󰋼 ", "RenderMarkdownInfo" },
  { "S", "savings",     "󱀇 ", "RenderMarkdownSuccess" },
  { "I", "idea",        "󰌵 ", "RenderMarkdownWarn" },
  { "p", "pros",        "󰔓 ", "RenderMarkdownSuccess" },
  { "c", "cons",        "󰔑 ", "RenderMarkdownError" },
  { "f", "fire",        "󰈸 ", "RenderMarkdownError" },
  { "k", "key",         "󰌆 ", "RenderMarkdownWarn" },
  { "w", "win",         "󰔸 ", "RenderMarkdownSuccess" },
  { "u", "up",          "󰔵 ", "RenderMarkdownSuccess" },
  { "d", "down",        "󰔳 ", "RenderMarkdownError" },
}

local custom_checkboxes = {}
for _, s in ipairs(checkbox_states) do
  local raw, name, icon, highlight = unpack(s)
  custom_checkboxes[name] = { raw = "[" .. raw .. "]", rendered = icon, highlight = highlight }
end
-- Canceled items read as struck out
custom_checkboxes.canceled.scope_highlight = "@markup.strikethrough"

return {
  "MeanderingProgrammer/render-markdown.nvim",
  dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-tree/nvim-web-devicons" },
  ft = { "markdown" },
  ---@module 'render-markdown'
  ---@type render.md.UserConfig
  opts = {
    -- Callout and checkbox-state completion, served through blink's "lsp" source
    completions = { lsp = { enabled = true } },
    checkbox = { custom = custom_checkboxes },
  },
}
