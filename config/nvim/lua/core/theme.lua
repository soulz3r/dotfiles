local M = {}

-- One registry drives plugin installation, command completion, and cycling.
M.registry = {
	{ name = "koda", repo = "oskarnurm/koda.nvim", priority = 1000 },
	{ name = "everforest", repo = "neanias/everforest-nvim", priority = 1000 },
	{ name = "hackerman", repo = "bjarneo/hackerman.nvim", dependencies = { "bjarneo/aether.nvim" } },
	{ name = "minmax", repo = "soulz3r/minmax.nvim" },
	{ name = "tokyonight", repo = "folke/tokyonight.nvim" },
	{ name = "catppuccin", repo = "catppuccin/nvim", plugin_name = "catppuccin" },
	{ name = "kanagawa", repo = "rebelot/kanagawa.nvim" },
	{ name = "rose-pine", repo = "rose-pine/neovim", plugin_name = "rose-pine" },
	{ name = "gruvbox", repo = "ellisonleao/gruvbox.nvim" },
	{ name = "nightfox", repo = "EdenEast/nightfox.nvim" },
	{ name = "github_dark", repo = "projekt0n/github-nvim-theme" },
	{ name = "vscode", repo = "Mofiqul/vscode.nvim" },
	{ name = "melange", repo = "savq/melange-nvim" },
	{ name = "nord", repo = "shaunsingh/nord.nvim" },
	{ name = "onedark", repo = "navarasu/onedark.nvim" },
	{ name = "sonokai", repo = "sainnhe/sonokai" },
	{ name = "edge", repo = "sainnhe/edge" },
	{ name = "material", repo = "marko-cerovac/material.nvim" },
	{ name = "dracula", repo = "Mofiqul/dracula.nvim" },
	{ name = "oxocarbon", repo = "nyoom-engineering/oxocarbon.nvim" },
	{ name = "base16-default-dark", repo = "RRethy/base16-nvim" },
	{ name = "plain", repo = "andreypopp/vim-colors-plain" },
}

local themes = {}
for _, theme in ipairs(M.registry) do themes[#themes + 1] = theme.name end
M.names = themes

function M.plugins()
	local specs = {}
	for _, theme in ipairs(M.registry) do
		local spec = { theme.repo, lazy = theme.name ~= "everforest" and theme.name ~= "koda" }
		if theme.plugin_name then spec.name = theme.plugin_name end
		if theme.priority then spec.priority = theme.priority end
		if theme.dependencies then spec.dependencies = theme.dependencies end
		if theme.name == "koda" then
			spec.config = function()
				require("koda").setup({ transparent = false })
			end
		elseif theme.name == "everforest" then
			spec.config = function()
				require("everforest").setup({ background = "hard" })
				vim.cmd.colorscheme("everforest")
			end
		end
		specs[#specs + 1] = spec
	end
	return specs
end

-- Normalize common editor surfaces after every colorscheme change.
-- Themes may leave these groups transparent or enable blending.
local opaque_surfaces = {
	"NormalNC", "NormalFloat", "EndOfBuffer", "SignColumn", "FoldColumn",
	"Folded", "FloatBorder", "FloatTitle", "FloatFooter", "Pmenu",
	"PmenuSbar", "PmenuThumb", "PmenuKind", "PmenuExtra", "WinSeparator",
	"VertSplit", "StatusLine", "StatusLineNC", "TabLine", "TabLineFill",
	"TabLineSel", "WinBar", "WinBarNC", "TelescopeNormal", "TelescopeBorder",
	"TelescopePromptNormal", "TelescopeResultsNormal", "TelescopePreviewNormal",
}

local function enforce_opaque_surfaces()
	local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
	local background = normal.bg or vim.api.nvim_get_color_by_name("#202A21")
	if not normal.bg then
		normal.bg = background
	end
	normal.blend = 0
	vim.api.nvim_set_hl(0, "Normal", normal)

	for _, name in ipairs(opaque_surfaces) do
		local highlight = vim.api.nvim_get_hl(0, { name = name, link = false })
		if highlight.bg == nil then
			highlight.bg = background
		end
		highlight.blend = 0
		vim.api.nvim_set_hl(0, name, highlight)
	end
end

local opaque_group = vim.api.nvim_create_augroup("CVIMOpaqueSurfaces", { clear = true })
vim.api.nvim_create_autocmd("ColorScheme", {
	group = opaque_group,
	callback = enforce_opaque_surfaces,
})

local function state_file() return vim.fn.stdpath("state") .. "/theme.txt" end
local function save(name)
	vim.fn.mkdir(vim.fn.stdpath("state"), "p")
	vim.fn.writefile({ name }, state_file())
end

local function load_saved()
	local path = state_file()
	if vim.fn.filereadable(path) == 0 then return "koda" end
	local lines = vim.fn.readfile(path)
	if #lines > 0 and vim.tbl_contains(themes, lines[1]) then return lines[1] end
	return "koda"
end

function M.setup()
	local function apply(name)
		if not vim.tbl_contains(themes, name) then
			vim.notify("Unknown theme: " .. name, vim.log.levels.ERROR)
			return
		end
		local ok, err = pcall(vim.cmd.colorscheme, name)
		if not ok then
			vim.notify("Could not load theme " .. name .. ": " .. tostring(err), vim.log.levels.WARN)
			return
		end
		save(name)
	end

	vim.api.nvim_create_user_command("Theme", function(args)
		if args.args == "" then
			vim.ui.select(themes, { prompt = "Colorscheme" }, function(choice)
				if choice then apply(choice) end
			end)
		else
			apply(args.args)
		end
	end, { nargs = "?", complete = function() return themes end, desc = "Select and persist colorscheme" })

	local function cycle(delta)
		local current = vim.g.colors_name or load_saved()
		local index = vim.fn.index(themes, current)
		if index < 0 then index = 0 end
		apply(themes[((index + delta) % #themes) + 1])
	end
	vim.api.nvim_create_user_command("ThemeNext", function() cycle(1) end, { desc = "Next colorscheme" })
	vim.api.nvim_create_user_command("ThemePrev", function() cycle(-1) end, { desc = "Previous colorscheme" })
	apply(load_saved())
end

return M
