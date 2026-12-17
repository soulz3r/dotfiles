return {
	{
		"soulz3r/minmax.nvim",
		lazy = false,
		priority = 1000,
		config = function()
			vim.cmd.colorscheme("minmax-phosphor")

			-- Temporary insert-indent flash. Stronger than the previous muted
			-- green so it reads clearly against listchars lead="." dots.
			local function set_insert_indent_hl()
				vim.api.nvim_set_hl(0, "MinMaxInsertIndent", {
					bg = "#4A6B55",
					underline = true,
					sp = "#8FBC8F",
				})
			end
			set_insert_indent_hl()

			vim.api.nvim_create_autocmd("ColorScheme", {
				group = vim.api.nvim_create_augroup("MinMaxInsertIndentHL", { clear = true }),
				callback = set_insert_indent_hl,
			})
		end,
	},
}
