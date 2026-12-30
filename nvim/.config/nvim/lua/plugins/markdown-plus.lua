-- Markdown editing: list continuation, indent and renumbering, tables, formatting.
-- Keymaps are buffer-local in markdown, mostly under <LocalLeader> (default `\`).
-- In insert mode, <CR>/<Tab>/<S-Tab>/<BS> act only inside lists and hand the key
-- back to blink.cmp elsewhere (see the plugin's "Interop with other plugins").
--
-- Features that obsidian.nvim already owns are turned off, so the two don't
-- compete: links (obsidian follows, creates and completes them) and footnotes.

-- markdown-plus takes ]b/[b for code-block jumps, shadowing Neovim's built-in
-- :bnext/:bprevious. It has no per-key switch, so drop those two buffer maps
-- after it installs them (its own FileType autocmd is registered first, in setup).
local shadowed_keys = { "]b", "[b" }

local function restore_buffer_keys(buf)
  for _, lhs in ipairs(shadowed_keys) do
    local map = vim.fn.maparg(lhs, "n", false, true)
    local is_ours = map.buffer == 1 and (map.rhs or ""):find("MarkdownPlus", 1, true)
    if is_ours then
      vim.keymap.del("n", lhs, { buffer = buf })
    end
  end
end

return {
  "YousefHadder/markdown-plus.nvim",
  ft = "markdown",
  opts = {
    features = {
      links = false,
      footnotes = false,
    },
  },
  config = function(_, opts)
    require("markdown-plus").setup(opts)

    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("markdown_plus_keys", { clear = true }),
      pattern = "markdown",
      callback = function(ev)
        vim.api.nvim_buf_call(ev.buf, function() restore_buffer_keys(ev.buf) end)
      end,
    })

    -- setup() already enabled the buffer that triggered loading
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.bo[buf].filetype == "markdown" then
        vim.api.nvim_buf_call(buf, function() restore_buffer_keys(buf) end)
      end
    end
  end,
}
