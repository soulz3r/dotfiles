local M = {}

function M.setup()
	-- Command line and completion UI.
	vim.opt.cmdheight = 0
	vim.opt.pumheight = 10
	vim.opt.pumborder = "rounded"
	vim.opt.pumblend = 0
	vim.opt.winblend = 0
	vim.opt.termguicolors = true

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
	vim.opt.signcolumn = "yes"
	vim.opt.scrolloff = 8
	vim.opt.sidescrolloff = 8
	vim.opt.wrap = false

	-- The minmax plugin owns the colorscheme. Do not override its highlights here.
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
