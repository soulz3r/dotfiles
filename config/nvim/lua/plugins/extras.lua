return {
	{
		"windwp/nvim-autopairs",
		event = "InsertEnter",
		opts = {},
	},
	{
		"folke/todo-comments.nvim",
		event = { "BufReadPost", "BufNewFile" },
		dependencies = { "nvim-lua/plenary.nvim" },
		opts = {},
	},
	{
		"stevearc/conform.nvim",
		event = { "BufWritePre" },
		opts = {
			formatters_by_ft = {
				c = { "clang_format" },
				cpp = { "clang_format" },
				lua = { "stylua" },
				python = { "black" },
				javascript = { "prettier" },
				typescript = { "prettier" },
				json = { "prettier" },
				markdown = { "prettier" },
			},
			format_on_save = function(bufnr)
				if vim.bo[bufnr].buftype ~= "" then
					return
				end
				return { timeout_ms = 1000, lsp_fallback = true }
			end,
		},
	},
	{
		"nvim-telescope/telescope-fzf-native.nvim",
		build = "make",
		dependencies = { "nvim-telescope/telescope.nvim" },
		config = function()
			require("telescope").load_extension("fzf")
		end,
	},
	{
		"hedyhli/outline.nvim",
		cmd = { "Outline", "OutlineOpen" },
		dependencies = {
			"nvim-treesitter/nvim-treesitter",
		},
		opts = {
			outline_window = {
				position = "right",
				width = 30,
				relative_width = true,
				auto_close = true,
				auto_jump = false,
				show_numbers = false,
				show_relative_numbers = false,
				wrap = false,
			},
			outline_items = {
				show_symbol_details = false,
				show_symbol_lineno = false,
				highlight_hovered_item = true,
				auto_set_cursor = true,
			},
			symbol_folding = {
				autofold_depth = 1,
				auto_unfold = {
					hovered = true,
					only = true,
				},
			},
			symbols = {
				filter = {
					"Class",
					"Constructor",
					"Enum",
					"Function",
					"Interface",
					"Module",
					"Namespace",
					"Struct",
					"Trait",
				},
			},
		},
		keys = {
			{
				"<leader>l/",
				"<cmd>Outline<cr>",
				desc = "Toggle symbol tree",
			},
		},
	},
}
