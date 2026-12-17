return {
	{
		"soulz3r/minmax.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			vim.cmd.colorscheme("minmax-phosphor")
			-- Use MinMax Phosphor's muted green for the temporary insert indent.
			vim.api.nvim_set_hl(0, "MinMaxInsertIndent", { bg = "#536B5B" })
		end,
	},
}
