return {
	{
		"goolord/alpha-nvim",
		event = "VimEnter",
		cond = function()
			return vim.fn.argc() == 0
		end,
		config = function()
			if vim.fn.argc() ~= 0 then
				return
			end

			local alpha = require("alpha")
			local dashboard = require("alpha.themes.dashboard")
			local icons = require("helpers.icons")
			local ui = icons.ui

			-- Use the shared Fastfetch logo, with a fallback if it is unavailable.
			local config_home = vim.env.XDG_CONFIG_HOME
			if not config_home or config_home == "" then
				config_home = vim.fn.expand("~/.config")
			end

			local header = {
				"  ███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗",
				"  ████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║",
				"  ██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║",
				"  ██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║",
				"  ██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║",
				"  ╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝",
			}

			local logo_path = config_home .. "/fastfetch/logo.txt"
			if vim.fn.filereadable(logo_path) == 1 then
				local logo = vim.fn.readfile(logo_path)
				if #logo > 0 then
					for index, line in ipairs(logo) do
						logo[index] = line:gsub("^%$1", "")
					end
					header = logo
				end
			end

			dashboard.section.header.val = header
			dashboard.section.header.opts.hl = "AlphaHeader"
			dashboard.section.buttons.val = {
				dashboard.button("f", ui.FindFile .. "  Find file", "<cmd>Telescope find_files<CR>"),
				dashboard.button("g", ui.FindText .. "  Find text", "<cmd>Telescope live_grep<CR>"),
				dashboard.button("r", ui.History .. "  Recent files", "<cmd>Telescope oldfiles<CR>"),
				dashboard.button(
					"e",
					ui.Folder .. "  File explorer",
					"<cmd>lua require('lazy').load({ plugins = { 'mini.files' } }); require('mini.files').open(vim.fn.getcwd())<CR>"
				),
				dashboard.button(
					"p",
					icons.git.Repo .. "  Projects",
					"<cmd>lua require('yap'); require('telescope').extensions.project.project()<CR>"
				),
				dashboard.button(
					"c",
					ui.Gear .. "  Neovim config",
					"<cmd>edit " .. vim.fn.fnameescape(vim.fn.stdpath("config") .. "/init.lua") .. "<CR>"
				),
				dashboard.button("l", icons.which_key.Plugins .. "  Lazy", "<cmd>Lazy<CR>"),
				dashboard.button("h", ui.Bug .. "  Health", "<cmd>checkhealth<CR>"),
				dashboard.button("q", ui.SignOut .. "  Quit", "<cmd>qa<CR>"),
			}
			dashboard.section.footer.val = ""
			dashboard.config.layout = {
				{ type = "padding", val = 3 },
				dashboard.section.header,
				{ type = "padding", val = 2 },
				{ type = "group", val = dashboard.section.buttons.val, opts = { spacing = 1 } },
				{ type = "padding", val = 2 },
			}
			alpha.setup(dashboard.config)
		end,
	},
}
