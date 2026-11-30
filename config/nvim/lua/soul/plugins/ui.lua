return {
	{ "nvim-lualine/lualine.nvim", dependencies = { "nvim-tree/nvim-web-devicons" }, event = "VeryLazy", opts = {
		options = { theme = "auto", globalstatus = true, section_separators = "", component_separators = "|" },
		sections = { lualine_a = { "mode" }, lualine_b = { "branch", "diff", "diagnostics" }, lualine_c = { { "filename", path = 1 } }, lualine_x = { "encoding", "fileformat", "filetype" }, lualine_y = { "progress" }, lualine_z = { "location" } },
	} },
	{ "akinsho/bufferline.nvim", version = "*", dependencies = { "nvim-tree/nvim-web-devicons" }, event = "VeryLazy", opts = { options = { diagnostics = "nvim_lsp", separator_style = "slant", always_show_bufferline = false } } },
	{ "goolord/alpha-nvim", dependencies = { "nvim-tree/nvim-web-devicons" }, event = "VimEnter", config = function()
		local alpha, dashboard = require("alpha"), require("alpha.themes.dashboard")
		dashboard.section.header.val = { " ██████╗██╗   ██╗██╗███╗   ███╗", "██╔════╝██║   ██║██║████╗ ████║", "██║     ██║   ██║██║██╔████╔██║", "██║     ╚██╗ ██╔╝██║██║╚██╔╝██║", "╚██████╗ ╚████╔╝ ██║██║ ╚═╝ ██║", " ╚═════╝  ╚═══╝  ╚═╝╚═╝     ╚═╝" }
		dashboard.section.buttons.val = {
			dashboard.button("f", " Find file", "<cmd>Telescope find_files<CR>"),
			dashboard.button("g", " Find text", "<cmd>Telescope live_grep<CR>"),
			dashboard.button("r", " Recent files", "<cmd>Telescope oldfiles<CR>"),
			dashboard.button("e", " File explorer", "<cmd>lua require('mini.files').open(vim.fn.getcwd())<CR>"),
			dashboard.button("q", " Quit", "<cmd>qa<CR>"),
		}
		alpha.setup(dashboard.config)
	end },
	{ "folke/which-key.nvim", event = "VeryLazy", opts = {} },
	{ "folke/trouble.nvim", cmd = "Trouble", dependencies = { "nvim-tree/nvim-web-devicons" }, opts = {} },
	{ "stevearc/dressing.nvim", event = "VeryLazy", opts = {} },
}
