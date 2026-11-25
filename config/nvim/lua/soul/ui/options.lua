local M = {}

function M.setup()
  vim.opt.number = true
  vim.opt.relativenumber = true
  vim.opt.cursorline = true
  vim.opt.signcolumn = "yes"
  vim.opt.wrap = false
  vim.opt.scrolloff = 4
  vim.opt.sidescrolloff = 8

  -- Use Kitty's ANSI palette instead of a GUI colorscheme.
  vim.opt.termguicolors = false
  vim.opt.background = "dark"
  vim.cmd("syntax enable")
  vim.cmd.colorscheme("default")

  -- Let Kitty draw the background, including its opacity and blur.
  vim.cmd([[
    highlight Normal ctermbg=NONE guibg=NONE
    highlight NormalNC ctermbg=NONE guibg=NONE
    highlight NormalFloat ctermbg=NONE guibg=NONE
    highlight FloatBorder ctermbg=NONE guibg=NONE
    highlight SignColumn ctermbg=NONE guibg=NONE
    highlight LineNr ctermbg=NONE guibg=NONE
    highlight CursorLine ctermbg=NONE guibg=NONE
    highlight CursorLineNr ctermbg=NONE guibg=NONE
    highlight FoldColumn ctermbg=NONE guibg=NONE
    highlight EndOfBuffer ctermbg=NONE guibg=NONE
    highlight VertSplit ctermbg=NONE guibg=NONE
    highlight WinSeparator ctermbg=NONE guibg=NONE
    highlight Pmenu ctermbg=NONE guibg=NONE
    highlight PmenuSel ctermbg=NONE guibg=NONE
  ]])
end

return M
