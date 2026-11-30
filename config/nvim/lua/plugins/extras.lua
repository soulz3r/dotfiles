return {
	{ "windwp/nvim-autopairs", event = "InsertEnter", opts = {} },
	{ "folke/todo-comments.nvim", event = { "BufReadPost", "BufNewFile" }, dependencies = { "nvim-lua/plenary.nvim" }, opts = {} },
	{ "stevearc/conform.nvim", event = { "BufWritePre" }, opts = {
		formatters_by_ft = { c = { "clang_format" }, cpp = { "clang_format" }, lua = { "stylua" }, python = { "black" }, javascript = { "prettier" }, typescript = { "prettier" }, json = { "prettier" }, markdown = { "prettier" } },
		format_on_save = function(bufnr)
			if vim.bo[bufnr].buftype ~= "" then return end
			return { timeout_ms = 1000, lsp_fallback = true }
		end,
	} },
	{ "kevinhwang91/nvim-ufo", event = "BufReadPost", dependencies = { "kevinhwang91/promise-async" }, config = function()
		vim.o.foldcolumn = "1"
		vim.o.foldlevel = 99
		vim.o.foldlevelstart = 99
		vim.o.foldenable = true
		require("ufo").setup()
	end },
	{ "nvim-telescope/telescope-fzf-native.nvim", build = "make", dependencies = { "nvim-telescope/telescope.nvim" }, config = function()
		require("telescope").load_extension("fzf")
	end },
}
