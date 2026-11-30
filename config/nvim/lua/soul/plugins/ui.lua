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
		config = function()
			local bufferline = require("bufferline")

			local function hl(name)
				return vim.api.nvim_get_hl(0, { name = name, link = false })
			end

			local function fg_or_nil(group)
				local value = hl(group)
				return value and value.fg or nil
			end

			local function sync_highlights()
				local normal = hl("Normal")
				local tabline = hl("TabLine")
				local selected = hl("TabLineSel")
				if not normal then return end

				local base_bg = (tabline and tabline.bg) or normal.bg
				local base_fg = (tabline and tabline.fg) or normal.fg
				local selected_bg = (selected and selected.bg) or normal.bg or base_bg
				local selected_fg = (selected and selected.fg) or normal.fg

				vim.api.nvim_set_hl(0, "BufferLineFill", { bg = base_bg })
				vim.api.nvim_set_hl(0, "BufferLineBackground", { bg = base_bg, fg = base_fg })
				vim.api.nvim_set_hl(0, "BufferLineBufferVisible", { bg = base_bg, fg = base_fg })
				vim.api.nvim_set_hl(0, "BufferLineBufferSelected", { bg = selected_bg, fg = selected_fg, bold = true })
				vim.api.nvim_set_hl(0, "BufferLineDuplicate", { bg = base_bg, fg = base_fg })
				vim.api.nvim_set_hl(0, "BufferLineDuplicateVisible", { bg = base_bg, fg = base_fg })
				vim.api.nvim_set_hl(0, "BufferLineDuplicateSelected", { bg = selected_bg, fg = selected_fg, bold = true })
				vim.api.nvim_set_hl(0, "BufferLineModified", { bg = base_bg, fg = fg_or_nil("DiagnosticWarn") or base_fg })
				vim.api.nvim_set_hl(0, "BufferLineModifiedVisible", { bg = base_bg, fg = fg_or_nil("DiagnosticWarn") or base_fg })
				vim.api.nvim_set_hl(0, "BufferLineModifiedSelected", { bg = selected_bg, fg = fg_or_nil("DiagnosticWarn") or selected_fg })
				vim.api.nvim_set_hl(0, "BufferLineSeparator", { bg = base_bg, fg = base_bg })
				vim.api.nvim_set_hl(0, "BufferLineSeparatorVisible", { bg = base_bg, fg = base_bg })
				vim.api.nvim_set_hl(0, "BufferLineSeparatorSelected", { bg = selected_bg, fg = selected_bg })
				vim.api.nvim_set_hl(0, "BufferLineIndicatorSelected", { bg = selected_bg, fg = fg_or_nil("Special") or selected_fg })
			end

			local options = {
				options = {
					mode = "buffers",
					separator_style = "thin",
					always_show_bufferline = true,
					sort_by = "insert_after_current",
					diagnostics = false,
					modified_icon = "",
					show_buffer_close_icons = false,
					show_close_icon = false,
				},
			}
			bufferline.setup(options)
			sync_highlights()

			vim.api.nvim_create_autocmd("ColorScheme", {
				group = vim.api.nvim_create_augroup("CVIMBufferlineThemeSync", { clear = true }),
				callback = function()
					bufferline.setup(options)
					sync_highlights()
				end,
			})
		end,
	},
	{
		"goolord/alpha-nvim",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		event = "VimEnter",
		config = function()
			local alpha, dashboard = require("alpha"), require("alpha.themes.dashboard")
			dashboard.section.header.val = {
				" ██████╗██╗   ██╗██╗███╗   ███╗",
				"██╔════╝██║   ██║██║████╗ ████║",
				"██║     ██║   ██║██║██╔████╔██║",
				"██║     ╚██╗ ██╔╝██║██║╚██╔╝██║",
				"╚██████╗ ╚████╔╝ ██║██║ ╚═╝ ██║",
				" ╚═════╝  ╚═══╝  ╚═╝╚═╝     ╚═╝",
			}
			dashboard.section.buttons.val = {
				dashboard.button("f", " Find file", "<cmd>Telescope find_files<CR>"),
				dashboard.button("g", " Find text", "<cmd>Telescope live_grep<CR>"),
				dashboard.button("r", " Recent files", "<cmd>Telescope oldfiles<CR>"),
				dashboard.button("e", " File explorer", "<cmd>lua require('mini.files').open(vim.fn.getcwd())<CR>"),
				dashboard.button("q", " Quit", "<cmd>qa<CR>"),
			}
			alpha.setup(dashboard.config)
		end,
	},
	{
		"folke/which-key.nvim",
		event = "VeryLazy",
		opts = {
			preset = "modern",
			spec = {
				{ "<leader>b", group = "Buffers" },
				{ "<leader>c", group = "Working directory / C tools" },
				{ "<leader>d", group = "Debug" },
				{ "<leader>f", group = "Find / Telescope" },
				{ "<leader>h", group = "Git hunks" },
				{ "<leader>l", group = "LSP" },
				{ "<leader>L", group = "Plugins" },
				{ "<leader>n", group = "Neovim" },
				{ "<leader>s", group = "Splits / windows" },
				{ "<leader>t", group = "Tabs / Typst" },
				{ "<leader>u", group = "UI toggles" },
			},
			icons = {
				mappings = true,
				keys = {
					Up = " ",
					Down = " ",
					Left = " ",
					Right = " ",
					C = "󰘴 ",
					M = "󰘵 ",
					S = "󰘶 ",
					CR = "󰌑 ",
					Esc = "󱊷 ",
					BS = "󰁮 ",
					Space = "󱁐 ",
					Tab = "󰌒 ",
				},
				breadcrumb = "»",
				separator = "›",
				group = "+",
			},
			win = { padding = { 2, 2 }, border = "rounded" },
			show_help = false,
			show_keys = true,
			plugins = {
				marks = true,
				registers = true,
				spelling = { enabled = true, suggestions = 20 },
				presets = {
					operators = true,
					motions = true,
					text_objects = true,
					windows = true,
					nav = true,
					z = true,
					g = true,
				},
			},
			disable = { buftypes = {}, filetypes = { "TelescopePrompt" } },
		},
	},
	{ "folke/trouble.nvim", cmd = "Trouble", dependencies = { "nvim-tree/nvim-web-devicons" }, opts = {} },
	{ "stevearc/dressing.nvim", event = "VeryLazy", opts = {} },
}
