-- Inactive windows mimic Rex's inactive-pane dimming, measured from screenshots: a FADE_ALPHA
-- overlay of a veil color that sits VEIL_SHIFT of the way from the background toward the
-- foreground. So contrast drops in both modes, and the background gets slightly lighter in
-- dark mode and slightly darker in light mode, with no explicit mode check. Measured:
--   dark:  bg #06101B -> #07121D, fg #B9CDD8 -> #95A7B2
--   light: bg #FFFFFF -> #FDFDFD, fg #1F2328 -> #4C4F53
local FADE_ALPHA = 0.2
local VEIL_SHIFT = 0.05

-- The veil RGB of the current colorscheme. tint.setup() only takes effect once, so the
-- transform reads this on every tint.refresh() instead of capturing colors at setup.
local veil = { 0, 0, 0 }

--- Recompute the veil from the colorscheme's Normal colors.
---@param bg integer The background color as a 0xRRGGBB integer
---@param fg integer The foreground color as a 0xRRGGBB integer
local function update_veil(bg, fg)
  local hex_to_rgb = require("tint.colors").hex_to_rgb
  local bg_rgb = { hex_to_rgb(string.format("#%06x", bg)) }
  local fg_rgb = { hex_to_rgb(string.format("#%06x", fg)) }
  for i = 1, 3 do
    veil[i] = bg_rgb[i] + (fg_rgb[i] - bg_rgb[i]) * VEIL_SHIFT
  end
end

--- Blend a color channel FADE_ALPHA of the way toward a target channel.
---@param c number The channel value
---@param target number The target channel value
---@return integer
local function blend(c, target)
  return math.floor(c + (target - c) * FADE_ALPHA + 0.5)
end

--- tint transform: overlay the veil on a color.
local function fade_toward_veil(r, g, b, _)
  return blend(r, veil[1]), blend(g, veil[2]), blend(b, veil[3])
end

return {
  "levouh/tint.nvim",
  config = function()
    local tint = require("tint")
    -- Only NeoVim's own splits are tinted: no FocusGained/FocusLost, since the terminal
    -- multiplexer already dims the whole pane when it loses focus.
    tint.setup({
      transforms = { fade_toward_veil },
      tint_background_colors = true,
      highlight_ignore_patterns = { "WinSeparator", "StatusLine", "lualine*" },
      focus_change_events = {
        focus   = { "WinEnter" },
        unfocus = { "WinLeave" },
      },
    })

    -- github-theme's lualine integration does `hi! link StatusLine Normal`, making StatusLine
    -- a link in tint's dim namespace that resolves to tinted Normal (dark in inactive windows).
    -- Fix: after each ColorScheme (once all sync callbacks have run), break the link globally
    -- with explicit colors, then call tint.refresh() so it re-captures StatusLine as explicit.
    -- StatusLine is in ignore_patterns so tint stores the explicit colors without tinting them.
    -- The refresh also re-tints everything with the veil of the new colorscheme.
    local function fix_by_color_scheme()
      local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
      if not (normal.fg and normal.bg) then return end
      vim.api.nvim_set_hl(0, "StatusLine", { fg = normal.fg, bg = normal.bg })
      update_veil(normal.bg, normal.fg)
      pcall(tint.refresh)
    end

    vim.api.nvim_create_autocmd("ColorScheme", {
      callback = function() vim.schedule(fix_by_color_scheme) end,
    })
    if vim.v.vim_did_enter == 1 then
      vim.schedule(fix_by_color_scheme)
    else
      vim.api.nvim_create_autocmd("VimEnter", {
        once = true,
        callback = function() vim.schedule(fix_by_color_scheme) end,
      })
    end
  end,
}
