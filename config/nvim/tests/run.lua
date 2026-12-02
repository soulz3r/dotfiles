local root = vim.fn.getcwd()
vim.opt.rtp:prepend(root)

local passed = 0
local function test(name, callback)
	local ok, err = pcall(callback)
	if not ok then
		error(("FAIL: %s\n%s"):format(name, err))
	end
	passed = passed + 1
	print("PASS: " .. name)
end

test("all Lua files parse", function()
	local files = vim.fn.glob(root .. "/**/*.lua", false, true)
	table.insert(files, root .. "/init.lua")

	for _, path in ipairs(files) do
		local chunk, err = loadfile(path)
		assert(chunk, ("%s: %s"):format(path, err))
	end
end)

test("plugin lifecycle starts once and cleans up in reverse order", function()
	local lifecycle = require("core.lifecycle")
	local calls = {}

	assert(lifecycle.start("first", function()
		table.insert(calls, "start-first")
		return function()
			table.insert(calls, "stop-first")
		end
	end))
	assert(lifecycle.start("first", function()
		error("setup must not run twice")
	end))
	assert(lifecycle.start("second", function()
		table.insert(calls, "start-second")
		return function()
			table.insert(calls, "stop-second")
		end
	end))

	assert(lifecycle.is_active("first"))
	assert(lifecycle.stop_all())
	assert(table.concat(calls, ",") == "start-first,start-second,stop-second,stop-first")
	assert(not lifecycle.is_active("first"))
	assert(not lifecycle.is_active("second"))
end)

test("core and UI setup", function()
	vim.g.mapleader = " "
	vim.g.maplocalleader = " "

	require("core.options").setup()
	assert(vim.o.clipboard == "unnamedplus")
	assert(vim.o.undofile)
	assert(vim.o.foldmethod == "manual", "nvim-ufo requires manual folding")
	assert(vim.o.undodir == vim.fn.stdpath("state") .. "/undo")
	assert(vim.fn.isdirectory(vim.o.undodir) == 1)
	assert(not vim.o.expandtab)
	assert(vim.o.tabstop == 8 and vim.o.shiftwidth == 8)
	assert(vim.o.autoindent and vim.o.smartindent)
	assert(vim.o.ignorecase and vim.o.smartcase and vim.o.incsearch and vim.o.hlsearch)
	assert(vim.o.inccommand == "split")
	assert(vim.o.splitbelow and vim.o.splitright)
	assert(vim.o.confirm and vim.o.updatetime == 250 and vim.o.timeoutlen == 500)
	assert(vim.o.breakindent and vim.o.linebreak)
	assert(vim.o.completeopt == "menuone,noselect")

	require("core.autocmds").setup()
	require("core.keymaps").setup()
	require("ui.float").setup()
	require("ui.statusline").setup()
	require("ui.options").setup()
	require("ui.diagnostics").setup()

	-- UI preferences are independent from editing behavior.
	assert(vim.o.cmdheight == 0)
	assert(vim.o.laststatus == 3, "global statusline should remain visible")
	assert(vim.o.showtabline == 2, "bufferline should remain visible")
	assert(vim.o.cursorline)
	assert(vim.o.signcolumn == "yes")
	assert(vim.o.scrolloff == 8)
	assert(vim.o.winborder == "rounded")
	assert(vim.o.pumblend == 0)
	assert(vim.o.termguicolors)
	assert(vim.g.health.style == "float")
	assert(#vim.api.nvim_get_autocmds({ group = "CVIMCore" }) > 0)

	local diagnostic_config = vim.diagnostic.config()
	assert(diagnostic_config.virtual_text == false, "diagnostics should not duplicate inline virtual text")
	assert(diagnostic_config.underline and diagnostic_config.severity_sort and diagnostic_config.signs)

	local diagnostic_autocmds = vim.api.nvim_get_autocmds({ group = "CVIMDiagnostics" })
	assert(#diagnostic_autocmds > 0)
	assert(
		vim.tbl_contains(
			vim.tbl_map(function(autocmd)
				return autocmd.event
			end, diagnostic_autocmds),
			"VimResized"
		),
		"diagnostic float limits should refresh after a resize"
	)
end)

test("statusline hides for readonly and MiniFiles floating windows", function()
	local original_laststatus = vim.o.laststatus
	vim.o.laststatus = 3

	local function open_float(filetype, modifiable)
		local buf = vim.api.nvim_create_buf(false, true)
		vim.bo[buf].filetype = filetype or "text"
		vim.bo[buf].modifiable = modifiable
		local win = vim.api.nvim_open_win(buf, false, {
			relative = "editor",
			row = 1,
			col = 1,
			width = 20,
			height = 3,
			style = "minimal",
		})
		return buf, win
	end

	local _, normal_win = open_float("text", true)
	vim.wait(100)
	assert(vim.o.laststatus == 3, "ordinary editable floats must not hide the statusline")
	vim.api.nvim_win_close(normal_win, true)

	local _, readonly_win = open_float("text", false)
	assert(vim.wait(500, function()
		return vim.o.laststatus == 0
	end), "readonly floating windows must hide the statusline")
	vim.api.nvim_win_close(readonly_win, true)
	assert(vim.wait(500, function()
		return vim.o.laststatus == 3
	end), "closing the readonly float must restore the previous statusline setting")

	local _, mini_win = open_float("minifiles", true)
	assert(vim.wait(500, function()
		return vim.o.laststatus == 0
	end), "MiniFiles floating windows must hide the statusline")
	vim.api.nvim_win_close(mini_win, true)
	assert(vim.wait(500, function()
		return vim.o.laststatus == 3
	end), "closing MiniFiles must restore the previous statusline setting")

	vim.o.laststatus = original_laststatus
end)

test("UI fallback highlights follow any active colorscheme", function()
	local colors = require("ui.colors")
	colors.setup()
	local autocmds = vim.api.nvim_get_autocmds({ group = "CVIMThemeHighlights" })
	assert(vim.tbl_contains(vim.tbl_map(function(item) return item.event end, autocmds), "ColorScheme"))

	-- Editor surfaces must not blend with the terminal. Keep the theme's
	-- foreground/background values while forcing blend to zero.
	vim.api.nvim_set_hl(0, "Normal", { fg = 0xffffff, bg = 0x123456, blend = 35 })
	vim.api.nvim_set_hl(0, "NormalNC", { fg = 0xeeeeee, bg = 0x234567, blend = 45 })
	vim.api.nvim_set_hl(0, "NormalFloat", { fg = 0xffffff, bg = 0x345678, blend = 60 })

	-- Bufferline groups are deliberately not overridden by the generic adapter.
	vim.api.nvim_set_hl(0, "BufferLineFill", { fg = 0xaabbcc, bg = 0x112233 })
	vim.api.nvim_set_hl(0, "BufferLineSeparator", { fg = 0xbbccdd, bg = 0x223344 })

	-- Simulate groups absent from an arbitrary theme. The adapter must link
	-- them to semantic groups instead of requiring a Koda-specific palette.
	vim.api.nvim_set_hl(0, "TelescopeNormal", {})
	vim.api.nvim_set_hl(0, "WhichKeyGroup", {})
	vim.api.nvim_set_hl(0, "AlphaHeader", {})
	vim.api.nvim_set_hl(0, "MiniIndentscopeSymbol", {})
	vim.api.nvim_set_hl(0, "MiniIndentscopeSymbolOff", {})
	vim.api.nvim_set_hl(0, "MiniIconsAzure", {})
	vim.api.nvim_set_hl(0, "MiniIconsGreen", {})
	colors.apply()

	assert(vim.api.nvim_get_hl(0, { name = "TelescopeNormal", link = true }).link == "NormalFloat")
	assert(vim.api.nvim_get_hl(0, { name = "WhichKeyGroup", link = true }).link == "Type")
	assert(vim.api.nvim_get_hl(0, { name = "AlphaHeader", link = true }).link == "Title")
	assert(vim.api.nvim_get_hl(0, { name = "MiniIndentscopeSymbol", link = true }).link == "NonText")
	assert(vim.api.nvim_get_hl(0, { name = "MiniIndentscopeSymbolOff", link = true }).link == "Comment")
	assert(vim.api.nvim_get_hl(0, { name = "MiniIconsAzure", link = true }).link == "DiagnosticInfo")
	assert(vim.api.nvim_get_hl(0, { name = "MiniIconsGreen", link = true }).link == "String")

	local normal = vim.api.nvim_get_hl(0, { name = "Normal" })
	local normal_nc = vim.api.nvim_get_hl(0, { name = "NormalNC" })
	local normal_float = vim.api.nvim_get_hl(0, { name = "NormalFloat" })
	assert(normal.bg == 0x123456 and normal.blend == 0, "Normal must retain its theme background and be opaque")
	assert(normal_nc.bg == 0x234567 and normal_nc.blend == 0, "NormalNC must retain its theme background and be opaque")
	assert(normal_float.blend == 60, "floating-window transparency must remain untouched")

	assert(vim.api.nvim_get_hl(0, { name = "BufferLineFill" }).bg == 0x112233,
		"the generic adapter must not override Bufferline backgrounds")
	assert(vim.api.nvim_get_hl(0, { name = "BufferLineSeparator" }).bg == 0x223344,
		"the generic adapter must not override Bufferline separators")
	assert(package.loaded.koda == nil, "generic UI theming must not depend on Koda")
end)

test("keymaps are registered and grouped", function()
	for _, mapping in ipairs({
		",,",
		"<C-h>",
		"<C-j>",
		"<C-k>",
		"<C-l>",
		" w",
		" q",
		" nm",
		" nc",
		" nC",
		" nr",
		" nv",
		" nS",
		" bb",
		" bn",
		" bp",
		" bd",
		" bD",
		" br",
		" tt",
		" tn",
		" tp",
		" td",
		" sv",
		" sh",
		" se",
		" sx",
		" so",
		" sr",
		" uw",
		" un",
		" ur",
		" us",
		" ul",
		" uc",
		" uS",
	}) do
		assert(vim.fn.maparg(mapping, "n") ~= "", "missing normal mapping: " .. mapping)
	end

	assert(vim.fn.maparg("jj", "i") ~= "", "missing insert-mode jj escape mapping")
	assert(vim.fn.maparg("p", "x") ~= "", "missing visual paste-without-yank-overwrite mapping")
end)

test("plugin specifications keep editing behavior native", function()
	local mini = require("plugins.mini")
	local tiny_cmdline = require("plugins.tiny_cmdline")
	local toggleterm = require("plugins.toggleterm")
	local theme_specs = require("core.theme").plugins()
	local minmax_spec
	for _, spec in ipairs(theme_specs) do
		if spec[1] == "soulz3r/minmax.nvim" then
			minmax_spec = spec
			break
		end
	end

	assert(minmax_spec, "Minmax Phosphor plugin must be registered")
	assert(minmax_spec.lazy == false, "default Minmax theme must load before startup theme selection")
	assert(minmax_spec.priority == 1000, "default Minmax theme must have colorscheme priority")
	assert(#mini >= 7)
	assert(mini[1][1] == "nvim-mini/mini.files")
	assert(mini[2][1] == "nvim-mini/mini.icons")
	assert(#toggleterm == 1)
	assert(toggleterm[1][1] == "akinsho/toggleterm.nvim")
	assert(tiny_cmdline[1] == "rachartier/tiny-cmdline.nvim")
	assert(package.searchpath("plugins.eyeliner", package.path) == nil)
end)

test("ToggleTerm reuses PowerShell when Git Bash is unavailable", function()
	local original_has = vim.fn.has
	local original_executable = vim.fn.executable
	local original_exepath = vim.fn.exepath
	local original_shell = vim.o.shell
	local original_program_files = vim.env.ProgramFiles
	local original_program_files_x86 = vim.env["ProgramFiles(x86)"]
	local original_local_app_data = vim.env.LOCALAPPDATA
	local original_preload = package.preload.toggleterm
	local original_loaded = package.loaded.toggleterm
	local original_terminal_preload = package.preload["toggleterm.terminal"]
	local original_terminal_loaded = package.loaded["toggleterm.terminal"]
	local captured

	vim.fn.has = function(feature)
		return feature == "win32" and 1 or original_has(feature)
	end
	vim.fn.executable = function()
		return 0
	end
	vim.fn.exepath = function()
		return ""
	end
	vim.o.shell = "powershell.exe"
	vim.env.ProgramFiles = nil
	vim.env["ProgramFiles(x86)"] = nil
	vim.env.LOCALAPPDATA = nil
	package.loaded.toggleterm = nil
	package.loaded["toggleterm.terminal"] = nil
	package.preload.toggleterm = function()
		return {
			setup = function(options)
				captured = options
			end,
		}
	end
	package.preload["toggleterm.terminal"] = function()
		return {
			Terminal = {
				new = function()
					return {
						toggle = function() end,
					}
				end,
			},
		}
	end

	require("plugins.toggleterm")[1].config()
	assert(captured and vim.o.shell == "powershell.exe")
	assert(vim.fn.maparg([[<C-\>]], "n") ~= "")
	assert(vim.fn.maparg([[<C-\>]], "t") ~= "")

	vim.fn.has = original_has
	vim.fn.executable = original_executable
	vim.fn.exepath = original_exepath
	vim.o.shell = original_shell
	vim.env.ProgramFiles = original_program_files
	vim.env["ProgramFiles(x86)"] = original_program_files_x86
	vim.env.LOCALAPPDATA = original_local_app_data
	package.preload.toggleterm = original_preload
	package.loaded.toggleterm = original_loaded
	package.preload["toggleterm.terminal"] = original_terminal_preload
	package.loaded["toggleterm.terminal"] = original_terminal_loaded
end)

test("UI2 uses native ephemeral messages and restores cleanly", function()
	local original_has = vim.fn.has
	local enabled_options
	local disable_calls = 0
	local ui2 = {
		enable = function(options)
			if options.enable == false then
				disable_calls = disable_calls + 1
			else
				enabled_options = options
			end
		end,
	}

	vim.fn.has = function(feature)
		if feature == "win32" then
			return 1
		end
		return original_has(feature)
	end

	package.loaded["vim._core.ui2"] = nil
	package.preload["vim._core.ui2"] = function()
		return ui2
	end
	package.loaded["ui.ui2"] = nil

	local manager = require("ui.ui2")
	assert(manager.available())
	assert(manager.setup())
	assert(manager.setup())
	assert(manager.is_enabled())
	assert(enabled_options.msg.targets == "msg")
	assert(enabled_options.msg.msg.timeout == 2000)
	assert(enabled_options.msg.msg.height == 0.35)
	assert(enabled_options.msg.pager.height == 0.85)

	assert(manager.restore())
	assert(manager.is_enabled() == false)
	assert(disable_calls == 1)

	vim.fn.has = original_has
	package.preload["vim._core.ui2"] = nil
	package.loaded["vim._core.ui2"] = nil
	package.loaded["ui.ui2"] = nil
end)

test("Tiny-cmdline failure keeps UI2 message handling active", function()
	local manager = require("ui.ui2")
	package.loaded["plugins.tiny_cmdline"] = nil
	local tiny = require("plugins.tiny_cmdline")
	local original_notify = vim.notify
	local notifications = {}

	vim.notify = function(message)
		table.insert(notifications, message)
	end
	package.preload["tiny-cmdline"] = function()
		return {
			adapters = { blink = function() end },
			setup = function()
				error("intentional setup failure")
			end,
		}
	end

	assert(manager.setup())
	tiny.config()

	assert(manager.is_enabled() == true, "Tiny-cmdline failure must not disable UI2")
	assert(vim.o.cmdheight == 0)
	assert(#notifications == 1)
	assert(notifications[1]:find("native command line", 1, true))
	assert(require("core.lifecycle").is_active("ui2"))

	vim.notify = original_notify
	package.preload["tiny-cmdline"] = nil
	manager.restore()
end)

test("message UI setup is idempotent", function()
	local messages = require("ui.messages")
	local original_ui2 = package.loaded["ui.ui2"]
	local setup_calls = 0

	package.loaded["ui.ui2"] = {
		setup = function()
			setup_calls = setup_calls + 1
			return true
		end,
	}

	assert(messages.setup())
	assert(messages.setup())
	assert(setup_calls == 1)
	assert(vim.api.nvim_get_commands({}).Messages == nil, "CVIM must leave the built-in :messages command untouched")

	package.loaded["ui.ui2"] = original_ui2
end)

test("health float interception applies shared geometry and restores API", function()
	local messages = require("ui.messages")
	local util = vim.lsp.util
	local original_preview = util.open_floating_preview
	local original_cmd = vim.cmd
	local original_notify = vim.notify
	local received

	vim.notify = function() end
	local preview_stub = function(_, _, options)
		received = options
		return {}, 1
	end
	util.open_floating_preview = preview_stub
	vim.cmd = function()
		util.open_floating_preview({ "health output" }, "text", {})
	end

	messages._run_health_command("checkhealth")
	assert(received and received.width > 0 and received.height > 0)
	assert(received.border == "rounded")
	assert(received.title == " Checkhealth ")
	assert(util.open_floating_preview == preview_stub)

	vim.cmd = function()
		error("intentional health failure")
	end
	messages._run_health_command("checkhealth")
	assert(util.open_floating_preview == preview_stub)

	util.open_floating_preview = original_preview
	vim.cmd = original_cmd
	vim.notify = original_notify
end)

test(":messages opens history in the shared float without restarting UI2", function()
	local messages = require("ui.messages")
	local original_exec2 = vim.api.nvim_exec2
	local original_schedule = vim.schedule
	local original_open_output = messages.open_output
	local executed, opened = {}, {}

	vim.api.nvim_exec2 = function(command, options)
		table.insert(executed, { command = command, options = options })
		return { output = "first message\nsecond message" }
	end
	vim.schedule = function(callback)
		callback()
	end
	messages.open_output = function(title, output, filetype)
		table.insert(opened, { title = title, output = output, filetype = filetype })
	end

	assert(messages._handle_command("messages"))
	assert(#executed == 1 and executed[1].command == "messages")
	assert(executed[1].options.output == true)
	assert(#opened == 1)
	assert(opened[1].title == "Messages")
	assert(opened[1].output == "first message\nsecond message")
	assert(opened[1].filetype == "text")
	assert(not messages._handle_command("messages clear"), ":messages clear must remain native")

	vim.api.nvim_exec2 = original_exec2
	vim.schedule = original_schedule
	messages.open_output = original_open_output
end)

test("inspection commands do not intercept highlight mutations", function()
	local messages = require("ui.messages")
	local original_exec2 = vim.api.nvim_exec2
	local original_schedule = vim.schedule
	local original_open_output = messages.open_output
	local executed, opened = {}, {}

	vim.api.nvim_exec2 = function(command, options)
		table.insert(executed, { command = command, options = options })
		return { output = "highlight output" }
	end
	vim.schedule = function(callback)
		callback()
	end
	messages.open_output = function(title, output)
		table.insert(opened, { title = title, output = output })
	end

	assert(messages._handle_command("highlight Normal"))
	assert(#executed == 1 and executed[1].command == "highlight Normal")
	assert(#opened == 1 and opened[1].output == "highlight output")

	assert(not messages._handle_command("highlight clear"))
	assert(not messages._handle_command("highlight default"))
	assert(#executed == 1, "mutating highlight commands must not be executed by the output handler")

	vim.api.nvim_exec2 = original_exec2
	vim.schedule = original_schedule
	messages.open_output = original_open_output
end)

test("help and Man command workspaces clean up temporary windows", function()
	local messages = require("ui.messages")
	local tab = vim.api.nvim_get_current_tabpage()
	local original_win = vim.api.nvim_get_current_win()
	local original_count = #vim.api.nvim_tabpage_list_wins(tab)

	messages._run_buffer_command("help help", "Help")
	local help_win = vim.api.nvim_get_current_win()
	assert(help_win ~= original_win)
	assert(vim.bo[vim.api.nvim_win_get_buf(help_win)].filetype == "help")
	assert(vim.api.nvim_get_current_tabpage() == tab)
	vim.api.nvim_win_close(help_win, true)
	assert(#vim.api.nvim_tabpage_list_wins(tab) == original_count)

	pcall(vim.api.nvim_del_user_command, "Man")
	vim.api.nvim_create_user_command("Man", function()
		vim.cmd("vsplit")
		vim.api.nvim_buf_set_lines(0, 0, -1, false, { "manual test output" })
		vim.bo.filetype = "man"
	end, {})

	messages._run_buffer_command("Man", "Man")
	local man_win = vim.api.nvim_get_current_win()
	local man_buf = vim.api.nvim_win_get_buf(man_win)
	assert(vim.bo[man_buf].filetype == "man")
	assert(vim.api.nvim_buf_get_lines(man_buf, 0, 1, false)[1] == "manual test output")
	assert(vim.api.nvim_get_current_tabpage() == tab)
	vim.api.nvim_win_close(man_win, true)
	assert(#vim.api.nvim_tabpage_list_wins(tab) == original_count)
	vim.api.nvim_del_user_command("Man")
end)

test("output windows use the shared float layout", function()
	local messages = require("ui.messages")
	local original_win = vim.api.nvim_get_current_win()

	messages.open_output("Regression", { "first line", "second line" }, "text")

	local win = vim.api.nvim_get_current_win()
	assert(win ~= original_win)
	local config = vim.api.nvim_win_get_config(win)
	local expected = require("ui.float").config("Regression")
	assert(config.relative == "editor")
	assert(config.width == expected.width and config.height == expected.height)
	assert(config.row == expected.row and config.col == expected.col)
	assert(vim.wo[win].wrap == false)
	assert(vim.api.nvim_buf_get_lines(0, 0, -1, false)[1] == "first line")

	vim.api.nvim_win_close(win, true)
	assert(vim.api.nvim_get_current_win() == original_win)
end)

print(("CVIM checks: %d passed"):format(passed))
