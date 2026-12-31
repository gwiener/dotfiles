-- Start screen: snacks.nvim dashboard (only the dashboard module is enabled)

local header_art = {
  " ██████╗ ██╗    ██╗",
  "██╔════╝ ██║    ██║",
  "██║  ███╗██║ █╗ ██║",
  "██║   ██║██║███╗██║",
  "╚██████╔╝╚███╔███╔╝",
  " ╚═════╝  ╚══╝╚══╝ ",
}

-- The gradient runs diagonally through these colorscheme groups, so it follows
-- the light/dark theme switch. Fallbacks cover a scheme that lacks a color.
local gradient_stops = {
  { group = "Keyword", fallback = 0xff7b72 },
  { group = "Function", fallback = 0xd2a8ff },
  { group = "Constant", fallback = 0x79c0ff },
}
local gradient_steps = 16
local gradient_prefix = "DashboardGradient"

local function group_fg(stop)
  local hl = vim.api.nvim_get_hl(0, { name = stop.group, link = false })
  return hl.fg or stop.fallback
end

local function mix(a, b, t)
  local function channel(shift)
    local ca = bit.band(bit.rshift(a, shift), 0xff)
    local cb = bit.band(bit.rshift(b, shift), 0xff)
    return bit.lshift(math.floor(ca + (cb - ca) * t + 0.5), shift)
  end
  return channel(16) + channel(8) + channel(0)
end

local function set_gradient_highlights()
  local colors = vim.tbl_map(group_fg, gradient_stops)
  local segments = #colors - 1
  for step = 1, gradient_steps do
    local position = (step - 1) / (gradient_steps - 1) * segments
    local segment = math.min(math.floor(position), segments - 1)
    local color = mix(colors[segment + 1], colors[segment + 2], position - segment)
    vim.api.nvim_set_hl(0, gradient_prefix .. step, { fg = color, bold = true })
  end
end

-- One text chunk per character, colored by its diagonal position
local function gradient_header()
  local chars_per_row = vim.tbl_map(vim.fn.strchars, header_art)
  local width = math.max(unpack(chars_per_row))
  local max_diagonal = width + 2 * (#header_art - 1)
  local chunks = {}
  for row, line in ipairs(header_art) do
    if row > 1 then
      table.insert(chunks, { "\n" })
    end
    -- Equal widths keep the rows aligned when each one is centered
    local padded = line .. string.rep(" ", width - vim.fn.strchars(line))
    for col = 1, width do
      local diagonal = col + 2 * (row - 1)
      local step = math.floor((diagonal - 1) / (max_diagonal - 1) * (gradient_steps - 1)) + 1
      table.insert(chunks, { vim.fn.strcharpart(padded, col - 1, 1), hl = gradient_prefix .. step })
    end
  end
  return { text = chunks, align = "center", padding = 2 }
end

local function in_mind_folder()
  local mind = vim.fn.resolve(vim.fn.expand("~/MIND"))
  local cwd = vim.fn.resolve(vim.fn.getcwd())
  return cwd == mind or vim.startswith(cwd, mind .. "/")
end

local function in_git_repo()
  return Snacks.git.get_root() ~= nil
end

return {
  "folke/snacks.nvim",
  priority = 1000,
  lazy = false,
  init = function()
    vim.api.nvim_create_autocmd("ColorScheme", {
      desc = "Recolor the dashboard header gradient",
      callback = set_gradient_highlights,
    })
  end,
  opts = function()
    set_gradient_highlights()
    return {
      dashboard = {
        enabled = true,
        preset = {
          -- Icons are Nerd Font escapes: literal glyphs get lost in some editors.
          -- Each icon takes a color from the header gradient.
          keys = {
            {
              icon = "\u{f0c7d}", -- md-file_search_outline
              icon_hl = gradient_prefix .. 1,
              key = "f",
              desc = "Find File",
              action = ":Telescope find_files",
            },
            {
              icon = "\u{f0eed}", -- md-file_plus_outline
              icon_hl = gradient_prefix .. 4,
              key = "n",
              desc = "New File",
              action = ":ene | startinsert",
            },
            {
              icon = "\u{f0eaf}", -- md-text_box_search_outline
              icon_hl = gradient_prefix .. 7,
              key = "g",
              desc = "Grep",
              action = ":Telescope live_grep",
            },
            {
              icon = "\u{f0645}", -- md-file_tree
              icon_hl = gradient_prefix .. 10,
              key = "e",
              desc = "File Tree",
              action = ":Neotree filesystem left",
            },
            {
              icon = "\u{f00f6}", -- md-calendar_today
              icon_hl = gradient_prefix .. 13,
              key = "d",
              desc = "Daily Note",
              action = ":Obsidian today",
              enabled = in_mind_folder,
            },
            {
              icon = "\u{f0a48}", -- md-exit_run
              icon_hl = gradient_prefix .. 16,
              key = "q",
              desc = "Quit",
              action = ":qa",
            },
          },
        },
        formats = {
          icon = function(item)
            if item.file and item.icon == "file" or item.icon == "directory" then
              return Snacks.dashboard.icon(item.file, item.icon)
            end
            return { item.icon, width = 2, hl = item.icon_hl or "icon" }
          end,
        },
        sections = {
          gradient_header,
          { section = "keys", padding = 1 },
          {
            icon = "\u{f02da}", -- md-history
            title = "Recent Files",
            section = "recent_files",
            cwd = true,
            indent = 2,
            padding = 1,
          },
          {
            icon = "\u{f0718}", -- md-source_commit
            title = "Recent Commits",
            section = "terminal",
            enabled = in_git_repo,
            -- Subjects are cut to fit the 58 columns, so no line wraps
            cmd = "git log -5 --color=always --format='%C(yellow)%h%C(reset) %<(34,trunc)%s %C(dim)%cr%C(reset)'",
            height = 5,
            indent = 2,
            padding = 1,
            ttl = 0,
          },
          { section = "startup" },
        },
      },
    }
  end,
}
