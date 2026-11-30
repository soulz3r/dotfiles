return {
	{ "neanias/everforest-nvim", priority = 1000, config = function() require("everforest").setup({ background = "hard" }); vim.cmd.colorscheme("everforest") end },
	{ "folke/tokyonight.nvim", lazy = true },
	{ "catppuccin/nvim", name = "catppuccin", lazy = true },
	{ "rebelot/kanagawa.nvim", lazy = true },
	{ "rose-pine/neovim", name = "rose-pine", lazy = true },
	{ "ellisonleao/gruvbox.nvim", lazy = true },
}
