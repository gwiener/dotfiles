-- Neovim configuration
vim.cmd("set expandtab")
vim.cmd("set tabstop=2")
vim.cmd("set softtabstop=2")
vim.cmd("set shiftwidth=2")

vim.g.mapleader = " "

-- Bootstrap lazy.nvim plugin manager
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)
  
-- Plugin setup
require("lazy").setup("plugins")
require("git-keys")
require("file-keys")
require("qf-keys")
require("completion")
require("rex-server")

-- Enable absolute line numbers
vim.opt.number = true
-- Enable relative line numbers
vim.opt.relativenumber = true
-- Highlight the current line
vim.opt.cursorline = true
-- Keep 10 lines visible above and below the cursor when scrolling
vim.opt.scrolloff = 10
vim.opt.clipboard = "unnamedplus"
vim.opt.guicursor = "n-v-c-sm:block,i-ci-ve:ver25-InsertCursor,r-cr-o:hor20"
vim.keymap.set('n', '<M-/>', ':nohlsearch<CR>')
vim.keymap.set('n', '<Esc>', '<Cmd>nohlsearch<CR>', { desc = "Clear search highlight" })
-- spelling
vim.opt.spelllang = 'en_us'
vim.opt.spell = true
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "lazy", "mason", "noice", "qf" },
  callback = function() vim.opt_local.spell = false end,
})

-- Reload files changed on disk, such as by Claude Code in another pane, when
-- their buffers have no unsaved changes. autoread alone only reloads when
-- Neovim happens to check, so check on focus, buffer switch and idle cursor.
vim.opt.autoread = true
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold", "TermLeave" }, {
  desc = "Reload files changed on disk",
  callback = function()
    if vim.fn.mode() ~= "c" and vim.fn.getcmdwintype() == "" then
      vim.cmd("checktime")
    end
  end,
})

-- Folding: driven by treesitter, files open fully expanded
vim.opt.foldmethod = "expr"
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
-- Show a definition's signature in place of the fold's first line, which for a
-- decorated function is a decorator (see lua/foldtext.lua)
vim.opt.foldtext = "v:lua.require'foldtext'.foldtext()"
-- Without this every file would open fully collapsed (foldlevel defaults to 0)
vim.opt.foldlevel = 99
-- One column, and none at all when the view has no folds to mark
vim.opt.foldcolumn = "auto:1"
vim.keymap.set("n", "<leader>uf", function()
  vim.wo.foldcolumn = vim.wo.foldcolumn == "0" and "auto:1" or "0"
end, { desc = "Toggle fold column" })

-- window borders
vim.opt.fillchars = {
  vert = "│", vertleft = "┤", vertright = "├", verthoriz = "┼", horiz = "─",
  -- foldsep defaults to "│", which draws a full-height bar beside every open fold
  foldopen = "▾", foldclose = "▸", foldsep = " ",
}
vim.api.nvim_set_hl(0, "WinSeparator", { fg = "#888888", bold = true })
