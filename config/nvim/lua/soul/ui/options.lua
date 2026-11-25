local M = {}

local function clear_backgrounds()
  for name in pairs(vim.api.nvim_get_hl(0, {})) do
    local highlights = vim.api.nvim_get_hl(0, {
      name = name,
      link = false,
    })

    highlights.bg = "NONE"
    highlights.ctermbg = "NONE"

    vim.api.nvim_set_hl(0, name, highlights)
  end

  -- Keep the editor, gutters, popup menus, and floating windows transparent.
  for _, name in ipairs({
    "Normal",
    "NormalNC",
    "NormalFloat",
    "FloatBorder",
    "FloatTitle",
    "SignColumn",
    "LineNr",
    "CursorLineNr",
    "FoldColumn",
    "EndOfBuffer",
    "MsgArea",
    "Pmenu",
    "PmenuSel",
    "PmenuSbar",
    "PmenuThumb",
  }) do
    vim.api.nvim_set_hl(0, name, {
      bg = "NONE",
      ctermbg = "NONE",
    })
  end
end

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
  vim.opt.cursorline = false
  vim.opt.number = true
  vim.opt.relativenumber = true
  vim.opt.numberwidth = 2
  vim.opt.signcolumn = "no"
  vim.opt.wrap = false
  vim.opt.scrolloff = 4
  vim.opt.sidescrolloff = 8

  -- Use Vim's built-in colors without overriding terminal detection.
  vim.cmd.colorscheme("vim")

  -- Remove background fills from the editor and plugin UI, including Mini.
  clear_backgrounds()
  local group = vim.api.nvim_create_augroup("SoulTransparentUI", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    pattern = "*",
    callback = clear_backgrounds,
  })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "VeryLazy",
    callback = clear_backgrounds,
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
