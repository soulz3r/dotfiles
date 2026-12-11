return {
	{
		"nvim-lualine/lualine.nvim",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		event = "VeryLazy",
		config = function()
			local lualine = require("lualine")
			local lazy_status = require("lazy.status")

			local function set_transparent()
				local groups = {
					"lualine_transparent",
					"lualine_a_normal",
					"lualine_b_normal",
					"lualine_c_normal",
					"lualine_x_normal",
					"lualine_y_normal",
					"lualine_z_normal",
					"lualine_a_insert",
					"lualine_b_insert",
					"lualine_c_insert",
					"lualine_x_insert",
					"lualine_y_insert",
					"lualine_z_insert",
					"lualine_a_visual",
					"lualine_b_visual",
					"lualine_c_visual",
					"lualine_x_visual",
					"lualine_y_visual",
					"lualine_z_visual",
					"lualine_a_replace",
					"lualine_b_replace",
					"lualine_c_replace",
					"lualine_x_replace",
					"lualine_y_replace",
					"lualine_z_replace",
					"lualine_a_command",
					"lualine_b_command",
					"lualine_c_command",
					"lualine_x_command",
					"lualine_y_command",
					"lualine_z_command",
					"lualine_a_inactive",
					"lualine_b_inactive",
					"lualine_c_inactive",
					"lualine_x_inactive",
					"lualine_y_inactive",
					"lualine_z_inactive",
				}

				for _, group in ipairs(groups) do
					vim.api.nvim_set_hl(0, group, { bg = "NONE" })
				end
			end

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

			set_transparent()

			vim.api.nvim_create_autocmd("ColorScheme", {
				group = vim.api.nvim_create_augroup("CVIMLualineThemeSync", { clear = true }),
				callback = function()
					set_transparent()
					lualine.refresh()
				end,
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
				always_show_bufferline = false,
			},
		},
	},
	{
		"folke/trouble.nvim",
		cmd = "Trouble",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		opts = {},
	},
	-- {
	-- 	"stevearc/dressing.nvim",
	-- 	event = "VeryLazy",
	-- 	opts = {},
	-- },
}

