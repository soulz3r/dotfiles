local M = {}

local function shell_quote(value)
    return "'" .. value:gsub("'", "'\\''") .. "'"
end

local function register_application_bindings(launcher)
    local appctl = launcher .. "/bin/appctl"
    local command = "bash " .. shell_quote(appctl) .. " bindings"
    local pipe = io.popen(command, "r")
    if not pipe then
        return
    end

    for line in pipe:lines() do
        local id, key, name, toggleable = line:match("^([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]+)$")
        if id and key and name and toggleable then
            local action = "bash " .. shell_quote(appctl) .. " toggle " .. shell_quote(id)
            local verb = toggleable == "true" and "Toggle " or "Launch "
            hl.bind(key, hl.dsp.exec_cmd(action), {
                description = verb .. name,
            })
        end
    end

    pipe:close()
end

function M.setup()
    local home = assert(os.getenv("HOME"), "HOME is not set")
    local launcher = home .. "/.config/launcher"

    hl.bind("Super_L", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-launcher"'), {
        release = true,
        description = "Toggle application launcher",
    })
    hl.bind("SUPER + SPACE", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-popup"'), {
        description = "Toggle Pop Launcher",
    })
    hl.bind("SUPER + SHIFT + Q", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/launcherctl" sessions'), {
        description = "Open Sessions menu",
    })

    -- User applications are registered from config/apps.json. The three
    -- permanent launcher interfaces above remain built-in and independent.
    register_application_bindings(launcher)

    hl.window_rule({
        name = "launcher-session",
        match = { class = "^launcher-session$" },
        float = true,
        center = true,
        size = "610 310",
        dim_around = true,
        focus_on_activate = true,
    })
end

return M
