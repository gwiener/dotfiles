-- github-theme links TelescopeSelection to CursorLine (barely visible in dark mode) and
-- leaves the borders in the plain Normal foreground. Color both with the theme's Title
-- accent instead: bright blue in dark mode, dark blue in light mode.
local SELECTION_ALPHA = 0.3

local function color_telescope()
  local accent = vim.api.nvim_get_hl(0, { name = "Title", link = false }).fg
  local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
  if not (accent and normal.bg) then
    return
  end
  local selection_bg = require("color-blend")(accent, normal.bg, SELECTION_ALPHA)
  vim.api.nvim_set_hl(0, "TelescopeSelection", { bg = selection_bg, bold = true })
  vim.api.nvim_set_hl(0, "TelescopeSelectionCaret", { fg = accent, bg = selection_bg, bold = true })
  -- The prompt/results/preview borders and titles link to these two
  vim.api.nvim_set_hl(0, "TelescopeBorder", { fg = accent })
  vim.api.nvim_set_hl(0, "TelescopeTitle", { fg = accent, bold = true })
end

return {
  "nvim-telescope/telescope.nvim",
  dependencies = {
    "nvim-lua/plenary.nvim",
    "nvim-telescope/telescope-live-grep-args.nvim",
    { "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
  },
  opts = function()
    local actions = require("telescope.actions")
    local delete_buffer = actions.delete_buffer
    return {
      defaults = {
        path_display = { "filename_first" },
        layout_strategy = "flex",
        layout_config = {
          flex = {
            flip_columns = 200,
            flip_lines = 30,
          },
        },
      },
      pickers = {
        lsp_document_symbols = {
          symbols = { "class", "function", "method", "constant", "constructor", "interface", "struct", "enum" },
        },
        buffers = {
          mappings = {
            i = { ["<C-d>"] = actions.delete_buffer },
            n = {
              ["<C-d>"] = delete_buffer,
              ["dd"] = delete_buffer,
            },
          },
        },
      },
    }
  end,
  config = function(_, opts)
    require("telescope").setup(opts)
    color_telescope()
    vim.api.nvim_create_autocmd("ColorScheme", {
      group = vim.api.nvim_create_augroup("TelescopeColors", { clear = true }),
      callback = color_telescope,
    })
    require("telescope").load_extension("live_grep_args")
    require("telescope").load_extension("fzf")
    local builtin = require("telescope.builtin")
    local lga = require("telescope").extensions.live_grep_args
    vim.keymap.set('n', '<leader>ff', builtin.git_files, { desc = "Find file (git)" })
    vim.keymap.set('n', '<leader>fF', builtin.find_files, { desc = "Find file (all)" })
    vim.keymap.set('n', '<leader>fg', lga.live_grep_args, { desc = "Find by grep" })
    vim.keymap.set('n', '<leader>fs', builtin.lsp_document_symbols, { desc = "Find symbol (file)" })
    vim.keymap.set('n', '<leader>fS', builtin.lsp_dynamic_workspace_symbols, { desc = "Find symbol (workspace)" })
    vim.keymap.set('n', '<leader>fr', builtin.lsp_references, { desc = "Find references" })
    vim.keymap.set('n', '<leader>fi', builtin.lsp_implementations, { desc = "Find implementations" })
    vim.keymap.set('n', '<leader>fd', builtin.diagnostics, { desc = "Find diagnostics" })
    vim.keymap.set('n', '<leader>fb', builtin.buffers, { desc = "Find buffer" })
  end
}
