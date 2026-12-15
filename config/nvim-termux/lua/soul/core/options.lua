local M = {}

function M.setup()
	vim.g.loaded_netrw = 1
	vim.g.loaded_netrwPlugin = 1

	-- Editing behavior.
	vim.opt.expandtab = true
	vim.opt.tabstop = 4
	vim.opt.shiftwidth = 4
	vim.opt.softtabstop = 4
	vim.opt.shiftround = true
	vim.opt.autoindent = true
	vim.opt.smartindent = true
	vim.opt.cursorline = true
	vim.opt.list = true
	vim.opt.listchars = {
		tab = "→ ",
		lead = "·",
		trail = "·",
		nbsp = "␣",
	}

	-- Search.
	vim.opt.ignorecase = true
	vim.opt.smartcase = true
	vim.opt.incsearch = true
	vim.opt.hlsearch = true
	vim.opt.inccommand = "split"

	-- Window and navigation behavior.
	vim.opt.splitbelow = true
	vim.opt.splitright = true
	vim.opt.mouse = "a"
	vim.opt.confirm = true
	vim.opt.updatetime = 250
	vim.opt.timeoutlen = 500
	vim.opt.completeopt = { "menuone", "noselect" }

	-- Wrapped lines remain readable without changing the buffer text.
	vim.opt.breakindent = true
	vim.opt.linebreak = true
	vim.opt.showbreak = "↳ "

	-- Keep Vim's native registers as the default on Termux.
	-- Use "+y and "+p explicitly for Android clipboard access.
	vim.opt.clipboard = ""

	local undo_dir = vim.fn.stdpath("state") .. "/undo"
	vim.fn.mkdir(undo_dir, "p")
	vim.opt.undodir = undo_dir
	vim.opt.undofile = true
end

return M
