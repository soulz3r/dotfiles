local M = {}

local transparent_groups = {
  "Normal",
  "NormalNC",
  "NormalFloat",
  "FloatBorder",
  "FloatTitle",
  "FloatFooter",
  "SignColumn",
  "FoldColumn",
  "LineNr",
  "CursorLineNr",
  "CursorLine",
  "EndOfBuffer",
  "WinSeparator",
  "VertSplit",
  "Pmenu",
  "PmenuBorder",
  "PmenuSbar",
  "PmenuThumb",
}

local function clear_backgrounds()
  for _, name in ipairs(transparent_groups) do
    local highlights = vim.api.nvim_get_hl(0, {
      name = name,
      link = false,
    })

    highlights.bg = "NONE"
    vim.api.nvim_set_hl(0, name, highlights)
  end
end

function M.setup()
  -- Keep the editor chrome quiet and close to classic Vim.
  vim.opt.cmdheight = 0
  vim.opt.pumheight = 10
  vim.opt.pumborder = "single"
  vim.opt.pumblend = 0

  vim.opt.showmode = false
  vim.opt.showtabline = 0
  vim.opt.laststatus = 0
  vim.opt.showcmd = false
  vim.opt.ruler = false
  vim.opt.title = false

  -- Familiar Vim editing area.
  vim.opt.cursorline = true
  vim.opt.number = true
  vim.opt.relativenumber = true
  vim.opt.numberwidth = 2
  vim.opt.signcolumn = "yes"
  vim.opt.wrap = false
  vim.opt.scrolloff = 4
  vim.opt.sidescrolloff = 8

  -- Use the built-in Vim-style palette and let Kitty draw the background.
  vim.opt.termguicolors = false
  vim.opt.background = "dark"
  vim.cmd.colorscheme("default")
  vim.opt.winborder = "single"
  vim.opt.fillchars:append({
    eob = " ",
    stl = " ",
    stlnc = " ",
  })

  -- GUI font (Neovide, etc.).
  vim.opt.guifont = "Maple Mono NF:h9"

  -- Health check UI.
  vim.g.health = { style = "float" }

  local group = vim.api.nvim_create_augroup("CVIMUIHighlights", {
    clear = true,
  })

  -- Reapply after colorscheme changes and after plugins define their groups.
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    callback = clear_backgrounds,
  })

  vim.api.nvim_create_autocmd("UIEnter", {
    group = group,
    once = true,
    callback = clear_backgrounds,
  })

  clear_backgrounds()
end

return M
