return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
		config = function()
			require("nvim-treesitter").setup({})
			vim.api.nvim_create_autocmd("FileType", {
				pattern = {
					"c", "lua", "vim", "bash", "markdown", "json", "yaml",
					"toml", "html", "css", "javascript", "typescript", "python",
					"rust", "cmake", "make", "gdscript", "typst", "haskell",
				},
				callback = function(args) pcall(vim.treesitter.start, args.buf) end,
			})
		end,
	},
}
