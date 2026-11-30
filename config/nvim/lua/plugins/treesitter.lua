return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
		config = function()
			require("nvim-treesitter").setup({})
			local parsers = {
				"c", "lua", "vim", "vimdoc", "bash", "query", "markdown",
				"markdown_inline", "json", "yaml", "toml", "html", "css",
				"javascript", "typescript", "python", "rust", "cmake", "make",
				"gdscript", "typst", "haskell",
			}
			pcall(function() require("nvim-treesitter").install(parsers) end)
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
