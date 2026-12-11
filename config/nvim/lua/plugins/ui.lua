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
				separator_style = "thin",
				always_show_bufferline = false,
			},
		},
		config = function(_, opts)
			local bufferline = require("bufferline")

			local function highlight(name)
				return vim.api.nvim_get_hl(0, { name = name, link = false })
			end

			local function sync_separator_highlights()
				local normal = highlight("BufferLineBackground")
				local visible = highlight("BufferLineBufferVisible")
				local selected = highlight("BufferLineBufferSelected")

				local normal_bg = normal.bg or visible.bg
				local selected_bg = selected.bg or normal_bg

				if normal_bg then
					vim.api.nvim_set_hl(0, "BufferLineSeparator", {
						fg = normal_bg,
						bg = normal_bg,
					})
					vim.api.nvim_set_hl(0, "BufferLineSeparatorVisible", {
						fg = normal_bg,
						bg = normal_bg,
					})
				end

				if selected_bg then
					vim.api.nvim_set_hl(0, "BufferLineSeparatorSelected", {
						fg = selected_bg,
						bg = selected_bg,
					})
				end
			end

			bufferline.setup(opts)
			sync_separator_highlights()

			vim.api.nvim_create_autocmd("ColorScheme", {
				group = vim.api.nvim_create_augroup("CVIMBufferlineThemeSync", { clear = true }),
				callback = function()
					bufferline.setup(opts)
					sync_separator_highlights()
				end,
			})
		end,
	},
	{ "folke/trouble.nvim", cmd = "Trouble", dependencies = { "nvim-tree/nvim-web-devicons" }, opts = {} },
	{ "stevearc/dressing.nvim", event = "VeryLazy", opts = {} },
}
