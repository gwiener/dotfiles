-- Quickfix and location list window keymaps.
-- Both window types share filetype "qf"; win_gettype() tells them apart.

-- Built-in :Cfilter / :Lfilter: keep (or with !, drop) entries matching a
-- pattern, e.g. :Cfilter! /\.sqlite/
vim.cmd.packadd("cfilter")

-- Jump to the entry under the cursor and dismiss the list in one chord.
local function jump_and_close()
  local list_win = vim.api.nvim_get_current_win()
  local is_loclist = vim.fn.win_gettype() == "loclist"
  vim.cmd(is_loclist and ".ll" or ".cc")
  -- Close by window id: the jump may land in a window that does not own the list.
  if vim.api.nvim_win_is_valid(list_win) then
    vim.api.nvim_win_close(list_win, true)
  end
end

vim.api.nvim_create_autocmd("FileType", {
  pattern = "qf",
  callback = function(ev)
    local opts = { buffer = ev.buf, desc = "Jump to entry and close list" }
    -- Ctrl-CR needs the kitty keyboard protocol (Ghostty has it; tmux needs
    -- extended-keys on). <leader><CR> is the terminal-independent fallback.
    vim.keymap.set("n", "<C-CR>", jump_and_close, opts)
    vim.keymap.set("n", "<leader><CR>", jump_and_close, opts)
  end,
})
