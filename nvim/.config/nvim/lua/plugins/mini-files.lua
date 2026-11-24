-- Miller-column file browser (yazi-like): directories open as columns
-- left to right. Edit the listing like text, then `=` to apply changes.
-- Inside the explorer: l/h in/out, L or <CR> open & close, q close, g? help.

--- Open at the current file, with the columns leading up to it from cwd,
--- or at cwd when the buffer has no file.
local function open_at_file()
  local files = require("mini.files")
  local path = vim.api.nvim_buf_get_name(0)
  if path == "" or vim.fn.filereadable(path) == 0 then
    files.open(nil, false)
  else
    files.open(path, false)
    files.reveal_cwd()
  end
end

--- Close the explorer when it's open, otherwise open it with `open`.
local function toggle(open)
  return function()
    if not require("mini.files").close() then open() end
  end
end

return {
  "nvim-mini/mini.files",
  version = "*",
  opts = {
    windows = {
      preview = true,
      width_focus = 30,
      width_nofocus = 20,
      width_preview = 60,
    },
    options = {
      -- Neo-tree keeps handling `nvim <dir>`
      use_as_default_explorer = false,
    },
  },
  init = function()
    -- <CR> = L: open file & close explorer, or go into a directory
    vim.api.nvim_create_autocmd("User", {
      pattern = "MiniFilesBufferCreate",
      callback = function(args)
        vim.keymap.set("n", "<CR>", "L", {
          buffer = args.data.buf_id, remap = true, desc = "Open and close explorer",
        })
      end,
    })
  end,
  keys = {
    { "-", toggle(open_at_file), desc = "File columns (current file)" },
    { "<leader>tc", toggle(open_at_file), desc = "File columns (current file)" },
    { "<leader>tC", toggle(function() require("mini.files").open(nil, false) end), desc = "File columns (cwd)" },
  },
}
