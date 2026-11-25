local M = {}

function M.setup()
  -- Command line and completion UI.
  vim.opt.cmdheight = 0
  vim.opt.pumheight = 10
  vim.opt.pumborder = "rounded"
  vim.opt.pumblend = 0

  -- UI visibility.
  vim.opt.showmode = false
  vim.opt.showtabline = 0
  vim.opt.laststatus = 0
  vim.opt.showcmd = false
  vim.opt.ruler = false
  vim.opt.title = false

  -- Editor appearance.
  vim.opt.cursorline = true
  vim.opt.number = true
  vim.opt.relativenumber = true
  vim.opt.numberwidth = 2
  vim.opt.signcolumn = "no"
  vim.opt.wrap = false
  vim.opt.scrolloff = 4
  vim.opt.sidescrolloff = 8

  -- Use Vim's built-in colors without overriding terminal detection.
  vim.cmd.colorscheme("vim")
  vim.api.nvim_set_hl(0, "CursorLine", {
    bg = "NONE",
    ctermbg = "NONE",
    underline = true,
    cterm = { underline = true },
  })

  vim.opt.winborder = "rounded"
  vim.opt.fillchars:append({
    eob = " ",
    stl = " ",
  })

  -- GUI font (Neovide, etc.).
  vim.opt.guifont = "Maple Mono NF:h9"

  -- Health check UI.
  vim.g.health = { style = "float" }
end

return M
