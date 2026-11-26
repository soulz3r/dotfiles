local M = {}

local function shell_quote(value)
    return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

-- Register a CLI program as a tab in the shared launcher Kitty session.
-- Arguments are passed as a list, never evaluated as shell source.
local function launch_cli(name, flags, keybind, description, title)
    assert(type(name) == "string" and name:match("^[%w][%w%._%+%-]*$"), "invalid CLI app name")
    assert(type(flags) == "table", "CLI app flags must be a table")
    assert(type(keybind) == "string" and keybind ~= "", "CLI app keybind is required")

    local home = assert(os.getenv("HOME"), "HOME is not set")
    local toggle = home .. "/.config/launcher/bin/toggle-cli"
    local args = { "bash", toggle, name, title or name }
    for _, flag in ipairs(flags) do
        args[#args + 1] = tostring(flag)
    end

    local command = {}
    for _, arg in ipairs(args) do
        command[#command + 1] = shell_quote(arg)
    end

    hl.bind(keybind, hl.dsp.exec_cmd(table.concat(command, " ")), {
        description = description or ("Toggle " .. (title or name)),
    })
end

function M.setup()
    local home = assert(os.getenv("HOME"), "HOME is not set")
    local launcher = home .. "/.config/launcher"

    -- Tap Super by itself to toggle the application launcher.
    hl.bind("Super_L", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-launcher"'), {
        release = true,
        description = "Toggle application launcher",
    })
    hl.bind("SUPER + SPACE", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-popup"'), {
        description = "Toggle Pop Launcher",
    })
    hl.bind("SUPER + E", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-explorer"'), {
        description = "Toggle file Explorer",
    })

    -- CLI apps are registered here. Add future terminal tools with one entry.
    launch_cli("cliamp", {}, "SUPER + M", "Toggle CLIamp", "CLIamp")

    -- One shared floating window serves every launcher tab. Keep the font
    -- unchanged and give full-screen-style TUIs enough room for their layouts.
    hl.window_rule({
        name = "launcher-session",
        match = { class = "^launcher-session$" },
        float = true, center = true, size = "1050 700",
        dim_around = true, focus_on_activate = true,
    })
end

return M
