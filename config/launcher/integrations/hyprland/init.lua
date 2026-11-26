local M = {}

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
    hl.bind("SUPER + M", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-cliamp"'), {
        description = "Toggle CLIamp",
    })

    -- Keep the shared launcher compact; all launcher tabs use this window.
    hl.window_rule({
        name = "launcher-session",
        match = { class = "^launcher-session$" },
        float = true, center = true, size = "610 310",
        dim_around = true, focus_on_activate = true,
    })

    -- Give CLIamp the same persistent compositor-managed popup geometry.
    -- Kitty owns its process; Hyprland owns its window size and placement.
    hl.window_rule({
        name = "launcher-cliamp",
        match = { class = "^launcher-cliamp$" },
        float = true, center = true, size = "900 600",
        dim_around = true, focus_on_activate = true,
    })
end

return M
