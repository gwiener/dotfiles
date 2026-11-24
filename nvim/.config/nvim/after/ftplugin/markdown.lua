-- Soft-wrapped prose: lines wrap at word boundaries, the file keeps its long lines.

vim.opt_local.wrap = true
vim.opt_local.linebreak = true
vim.opt_local.smoothscroll = true

-- Wrapped lines keep their indent; in list items they align under the item's text
vim.opt_local.breakindent = true
vim.opt_local.breakindentopt = "list:-1"

-- List items as matched by "list:-1": the runtime ftplugin's pattern, with numbered
-- and bulleted items allowed a task checkbox ("- [ ] ", "1. [x] ") as part of the
-- marker, so wrapped task text lines up past the box. The footnote branch is kept.
vim.opt_local.formatlistpat = [=[^\s*\(\d\+\.\|[-*+]\)\s\+\(\[.\]\s\+\)\=\|^\[^\ze[^\]]\+\]:\&^.\{4\}]=]

-- Move by screen line within wrapped paragraphs; a count (5j) still moves by file line
for _, key in ipairs({ "j", "k" }) do
  vim.keymap.set({ "n", "x" }, key, function()
    return vim.v.count == 0 and "g" .. key or key
  end, { buffer = true, expr = true, desc = "Move by screen line" })
end
