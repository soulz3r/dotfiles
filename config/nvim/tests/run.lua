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

test("editing defaults and terminal colors", function()
  require("soul.core.options").setup()
  require("soul.core.autocmds").setup()
  require("soul.ui").setup()

  assert(vim.o.autoindent)
  assert(vim.o.smartindent)
  assert(vim.o.expandtab)
  assert(vim.o.shiftwidth == 2)
  assert(vim.o.tabstop == 2)
  assert(vim.o.clipboard == "unnamedplus")
  assert(vim.o.cmdheight == 1)
  assert(vim.o.termguicolors == false)
  assert(vim.o.background == "dark")
  assert(vim.o.number)
  assert(vim.o.relativenumber)

  local normal = vim.fn.execute("highlight Normal")
  assert(normal:find("ctermbg=NONE", 1, true), "Normal must keep Kitty's terminal background")
  assert(normal:find("guibg=NONE", 1, true), "Normal must not paint a GUI background")

  local autocmds = vim.api.nvim_get_autocmds({ group = "CVIMCore" })
  assert(#autocmds > 0)
  assert(
    #vim.api.nvim_get_autocmds({ group = "CVIMCore", event = "BufWinEnter" }) == 0,
    "comment continuation must not be disabled on buffer entry"
  )
end)

test("existing keymaps remain registered", function()
  require("soul.core.keymaps").setup()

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

  assert(vim.fn.maparg(" nm", "n"):find("messages", 1, true))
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
  local lockfile = vim.json.decode(table.concat(vim.fn.readfile(root .. "/lazy-lock.json"), "\n"))

  assert(#mini == 5)
  assert(mini[2].opts and mini[3].opts and mini[4].opts and mini[5].opts)
  assert(lockfile["mini.files"] and lockfile["mini.icons"])
  assert(lockfile["tiny-cmdline.nvim"] == nil)
  assert(lockfile["minmax.nvim"] == nil)
  assert(lockfile["toggleterm.nvim"] and lockfile["telescope.nvim"])
  assert(lockfile["nvim-treesitter"] and lockfile["plenary.nvim"])
  assert(lockfile["blink.cmp"] == nil)
  assert(vim.fn.filereadable(root .. "/lua/soul/plugins/minmax.lua") == 0)
  assert(vim.fn.filereadable(root .. "/lua/soul/plugins/tiny_cmdline.lua") == 0)
end)

test("Treesitter installs missing parsers and attaches shell buffers", function()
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
        requested = { languages = languages, options = options }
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
  assert(not vim.tbl_contains(requested.languages, "lua"))
  assert(vim.tbl_contains(requested.languages, "bash"))
  assert(vim.tbl_contains(requested.languages, "markdown_inline"))
  assert(type(install_callback) == "function")

  local autocmds = vim.api.nvim_get_autocmds({ group = "CVIMTreesitter", event = "FileType" })
  assert(#autocmds == 1)

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].filetype = "sh"
  autocmds[1].callback({ buf = buf, match = "sh" })
  assert(started and started.buf == buf and started.lang == "bash")

  started = nil
  install_callback(nil, true)
  assert(started and started.buf == buf and started.lang == "bash")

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

test("ToggleTerm preserves the configured Windows shell", function()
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
          return { toggle = function() end }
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

print(("CVIM checks: %d passed"):format(passed))
