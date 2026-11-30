local M = {}
local themes = { "everforest", "tokyonight", "catppuccin", "kanagawa", "rose-pine", "gruvbox" }
local function state_file() return vim.fn.stdpath("state") .. "/theme.txt" end
local function save(name) vim.fn.mkdir(vim.fn.stdpath("state"), "p"); vim.fn.writefile({ name }, state_file()) end
local function load_saved()
	local path = state_file()
	if vim.fn.filereadable(path) == 0 then return "everforest" end
	local lines = vim.fn.readfile(path)
	if #lines > 0 and lines[1] ~= "" then return lines[1] end
	return "everforest"
end
function M.setup()
	local function apply(name)
		if not vim.tbl_contains(themes, name) then vim.notify("Unknown theme: " .. name, vim.log.levels.ERROR); return end
		local ok, err = pcall(vim.cmd.colorscheme, name)
		if not ok then vim.notify("Could not load theme " .. name .. ": " .. tostring(err), vim.log.levels.WARN); return end
		save(name)
	end
	vim.api.nvim_create_user_command("Theme", function(args)
		if args.args == "" then
			vim.ui.select(themes, { prompt = "Colorscheme" }, function(choice) if choice then apply(choice) end end)
		else apply(args.args) end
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
