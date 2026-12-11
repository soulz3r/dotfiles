return {
	{
		"nvim-lualine/lualine.nvim",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		event = "VeryLazy",
		config = function()
			local lualine = require("lualine")
			local lazy_status = require("lazy.status")
			lualine.setup({
				options = {
					theme = "auto",
					globalstatus = true,
					disabled_filetypes = {
						statusline = { "alpha" },
						winbar = { "alpha" },
					},
					section_separators = "",
					component_separators = "|",
				},
				sections = {
					lualine_a = { "mode" },
					lualine_b = { "branch", "diff", "diagnostics" },
					lualine_c = { { "filename", path = 1 } },
					lualine_x = {
						{ lazy_status.updates, cond = lazy_status.has_updates },
						"encoding",
						"fileformat",
						"filetype",
					},
					lualine_y = { "progress" },
					lualine_z = { "location" },
				},
			})
			vim.api.nvim_create_autocmd("ColorScheme", {
				group = vim.api.nvim_create_augroup("CVIMLualineThemeSync", { clear = true }),
				callback = function() lualine.refresh() end,
			})
		end,
	},
	{
		"akinsho/bufferline.nvim",
		version = "*",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		event = "VeryLazy",
		opts = {
			options = {
				diagnostics = "nvim_lsp",
				separator_style = "slant",
				always_show_bufferline = false,
			},
			highlights = {
				separator = { fg = "NONE", bg = "NONE" },
				separator_visible = { fg = "NONE", bg = "NONE" },
				separator_selected = { fg = "NONE", bg = "NONE" },
			},
		},
	},
	{ "folke/trouble.nvim", cmd = "Trouble", dependencies = { "nvim-tree/nvim-web-devicons" }, opts = {} },
	{ "stevearc/dressing.nvim", event = "VeryLazy", opts = {} },
}
