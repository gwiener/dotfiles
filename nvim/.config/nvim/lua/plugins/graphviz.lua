return {
  'liuchengxu/graphviz.vim',
  ft = { 'dot', 'gv' },
  init = function()
    -- Set your preferred live preview reader (e.g., 'open' for macOS, 'xdg-open' for Linux)
    vim.g.graphviz_viewer = 'open' 
    vim.g.graphviz_output_format = 'svg'
  end
}
