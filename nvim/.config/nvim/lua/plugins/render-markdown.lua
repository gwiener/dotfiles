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

-- Blend color `fg` over color `bg` (both 0xRRGGBB integers) by `alpha`
local function blend(fg, bg, alpha)
  local result = 0
  for shift = 0, 16, 8 do
    local f = bit.band(bit.rshift(fg, shift), 0xff)
    local b = bit.band(bit.rshift(bg, shift), 0xff)
    local mixed = math.floor(f * alpha + b * (1 - alpha) + 0.5)
    result = bit.bor(result, bit.lshift(mixed, shift))
  end
  return result
end

-- H1's default background links to DiffText, which github-theme makes a plain
-- grey, so H1 looks plainer than H2-H4 (tinted DiffAdd/Change/Delete).
-- Tint it with the H1 heading color instead, in both light and dark themes.
local function tint_h1_background()
  local heading = vim.api.nvim_get_hl(0, { name = "@markup.heading.1.markdown", link = false })
  local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
  if not (heading.fg and normal.bg) then
    return
  end
  local bg = blend(heading.fg, normal.bg, 0.2)
  vim.api.nvim_set_hl(0, "RenderMarkdownH1Bg", { bg = bg, fg = heading.fg, bold = true })
end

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
  config = function(_, opts)
    require("render-markdown").setup(opts)
    tint_h1_background()
    vim.api.nvim_create_autocmd("ColorScheme", {
      group = vim.api.nvim_create_augroup("RenderMarkdownH1Tint", { clear = true }),
      callback = tint_h1_background,
    })
  end,
}
