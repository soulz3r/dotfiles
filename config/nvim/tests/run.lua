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
  local lifecycle = require("soul.core.lifecycle")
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

  require("soul.core.options").setup()
  require("soul.core.autocmds").setup()
  require("soul.core.keymaps").setup()
  require("soul.ui.float").setup()
  require("soul.ui.options").setup()
  require("soul.ui.diagnostics").setup()

  assert(vim.o.expandtab)
  assert(vim.o.autoindent)
  assert(not vim.o.smartindent)
  assert(vim.o.clipboard == "unnamedplus")
  assert(vim.o.cmdheight == 0)
  assert(vim.o.shiftwidth == 4)
  assert(vim.o.softtabstop == 4)
  assert(vim.o.tabstop == 4)

  vim.bo.filetype = "lua"
  assert(vim.bo.shiftwidth == 4)
  assert(vim.bo.softtabstop == 4)
  assert(vim.bo.tabstop == 4)

  vim.bo.filetype = "c"
  assert(vim.bo.shiftwidth == 4)
  assert(vim.bo.softtabstop == 4)
  assert(vim.bo.tabstop == 4)
  assert(vim.o.winborder == "rounded")
  assert(vim.o.pumblend == 0)
  assert(vim.g.health.style == "float")
  assert(#vim.api.nvim_get_autocmds({ group = "CVIMCore" }) > 0)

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
    " cd",
    " cr",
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

  assert(vim.fn.maparg(",,", "i") ~= "")
  assert(vim.fn.maparg(",,", "x") ~= "")
end)

test("platform and path helpers load", function()
  local platform = require("soul.core.platform")
  local paths = require("soul.core.helpers.paths")

  assert(type(platform.is_windows) == "boolean")
  assert(type(platform.is_wsl) == "boolean")
  assert(type(platform.name) == "string")
  assert(type(paths.projects) == "string" and paths.projects ~= "")

  if platform.is_windows then
    assert(vim.o.shellcmdflag:find("UTF8Encoding", 1, true))
    assert(vim.o.shellpipe == "> %s 2>&1")
    assert(vim.o.shellredir == "> %s 2>&1")
  end
end)

test("plugin specifications and lockfile agree", function()
  local mini = require("soul.plugins.mini")
  local minmax = require("soul.plugins.minmax")
  local tiny_cmdline = require("soul.plugins.tiny_cmdline")
  local toggleterm = require("soul.plugins.toggleterm")
  local lockfile = vim.json.decode(table.concat(vim.fn.readfile(root .. "/lazy-lock.json"), "\n"))

  assert(#mini == 5)
  assert(#minmax == 1)
  assert(#toggleterm == 1)
  assert(toggleterm[1][1] == "akinsho/toggleterm.nvim")
  assert(tiny_cmdline[1] == "rachartier/tiny-cmdline.nvim")
  assert(lockfile["mini.files"] and lockfile["mini.icons"])
  assert(lockfile["tiny-cmdline.nvim"] and lockfile["toggleterm.nvim"] and not lockfile["blink.cmp"])
end)

test("Treesitter requests parsers and attaches shell buffers", function()
  local original_preload = package.preload["nvim-treesitter"]
  local original_loaded = package.loaded["nvim-treesitter"]
  local original_start = vim.treesitter.start
  local original_get_lang = vim.treesitter.language.get_lang
  local original_schedule = vim.schedule
  local requested
  local started
  local install_callback

  package.loaded["nvim-treesitter"] = nil
  package.preload["nvim-treesitter"] = function()
    return {
      get_installed = function()
        return { "lua" }
      end,
      install = function(languages, options)
        requested = {
          languages = languages,
          options = options,
        }

        return {
          await = function(_, callback)
            install_callback = callback
          end,
        }
      end,
    }
  end

  vim.treesitter.language.get_lang = function(filetype)
    return filetype == "c" and "c" or filetype
  end
  vim.treesitter.start = function(buf, lang)
    started = { buf = buf, lang = lang }
  end
  vim.schedule = function(callback)
    callback()
  end

  package.loaded["soul.plugins.treesitter"] = nil
  local spec = require("soul.plugins.treesitter")
  assert(spec.lazy == false)
  assert(spec.build == ":TSUpdate")
  spec.config()

  assert(requested and requested.options.max_jobs == 2)
  assert(vim.tbl_contains(requested.languages, "c"))
  assert(not vim.tbl_contains(requested.languages, "lua"), "installed parsers should not be requested again")
  assert(vim.tbl_contains(requested.languages, "bash"))
  assert(vim.tbl_contains(requested.languages, "markdown_inline"))
  assert(type(install_callback) == "function")

  local autocmds = vim.api.nvim_get_autocmds({
    group = "CVIMTreesitter",
    event = "FileType",
  })
  assert(#autocmds == 1)

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].filetype = "sh"

  autocmds[1].callback({
    buf = buf,
    match = "sh",
  })
  assert(started and started.buf == buf and started.lang == "bash")

  started = nil
  install_callback(nil, true)
  assert(
    started and started.buf == buf and started.lang == "bash",
    "buffers opened before parser installation should attach after installation completes"
  )

  vim.treesitter.start = original_start
  vim.treesitter.language.get_lang = original_get_lang
  vim.schedule = original_schedule
  package.preload["nvim-treesitter"] = original_preload
  package.loaded["nvim-treesitter"] = original_loaded
  package.loaded["soul.plugins.treesitter"] = nil
  vim.api.nvim_buf_delete(buf, { force = true })
end)

test("PowerShell resolution falls back to Windows PowerShell", function()
  local original_executable = vim.fn.executable
  local original_exepath = vim.fn.exepath
  local original_pwsh = vim.env.PWSH
  local original_paths = package.loaded["soul.core.helpers.paths"]
  local expected = "C:/Windows/System32/WindowsPowerShell/v1.0/powershell.exe"

  vim.env.PWSH = nil
  vim.fn.executable = function()
    return 0
  end
  vim.fn.exepath = function(name)
    return name == "powershell.exe" and expected or ""
  end
  package.loaded["soul.core.helpers.paths"] = nil

  local paths = require("soul.core.helpers.paths")
  assert(paths.pwsh == expected)

  vim.fn.executable = original_executable
  vim.fn.exepath = original_exepath
  vim.env.PWSH = original_pwsh
  package.loaded["soul.core.helpers.paths"] = original_paths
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

  require("soul.plugins.toggleterm")[1].config()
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
  package.loaded["soul.ui.ui2"] = nil

  local manager = require("soul.ui.ui2")
  assert(manager.available())
  assert(manager.setup())
  assert(manager.setup())
  assert(manager.is_enabled())
  assert(enabled_options.msg.targets == "msg")
  assert(enabled_options.msg.msg.timeout == 3500)
  assert(enabled_options.msg.msg.height == 0.35)
  assert(enabled_options.msg.pager.height == 0.85)

  assert(manager.restore())
  assert(manager.is_enabled() == false)
  assert(disable_calls == 1)

  vim.fn.has = original_has
  package.preload["vim._core.ui2"] = nil
  package.loaded["vim._core.ui2"] = nil
  package.loaded["soul.ui.ui2"] = nil
end)

test("Tiny-cmdline failure keeps UI2 message handling active", function()
  local manager = require("soul.ui.ui2")
  package.loaded["soul.plugins.tiny_cmdline"] = nil
  local tiny = require("soul.plugins.tiny_cmdline")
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
  assert(require("soul.core.lifecycle").is_active("ui2"))

  vim.notify = original_notify
  package.preload["tiny-cmdline"] = nil
  manager.restore()
end)

test("message UI setup is idempotent", function()
  local messages = require("soul.ui.messages")
  local original_ui2 = package.loaded["soul.ui.ui2"]
  local setup_calls = 0

  package.loaded["soul.ui.ui2"] = {
    setup = function()
      setup_calls = setup_calls + 1
      return true
    end,
  }

  assert(messages.setup())
  assert(messages.setup())
  assert(setup_calls == 1)
  assert(vim.api.nvim_get_commands({}).Messages == nil, "CVIM must leave the built-in :messages command untouched")

  package.loaded["soul.ui.ui2"] = original_ui2
end)

test("health float interception applies shared geometry and restores API", function()
  local messages = require("soul.ui.messages")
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
  local messages = require("soul.ui.messages")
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
  local messages = require("soul.ui.messages")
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
  local messages = require("soul.ui.messages")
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
  local messages = require("soul.ui.messages")
  local original_win = vim.api.nvim_get_current_win()

  messages.open_output("Regression", { "first line", "second line" }, "text")

  local win = vim.api.nvim_get_current_win()
  assert(win ~= original_win)
  local config = vim.api.nvim_win_get_config(win)
  local expected = require("soul.ui.float").config("Regression")
  assert(config.relative == "editor")
  assert(config.width == expected.width and config.height == expected.height)
  assert(config.row == expected.row and config.col == expected.col)
  assert(vim.wo[win].wrap == false)
  assert(vim.api.nvim_buf_get_lines(0, 0, -1, false)[1] == "first line")

  vim.api.nvim_win_close(win, true)
  assert(vim.api.nvim_get_current_win() == original_win)
end)

print(("CVIM checks: %d passed"):format(passed))
