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
    hl.bind("SUPER + E", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-yazi"'), {
        description = "Toggle Yazi",
    })
    hl.bind("SUPER + M", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-cliamp"'), {
        description = "Toggle CLIamp",
    })
    hl.bind("SUPER + N", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-neovim"'), {
        description = "Toggle Neovim",
    })
    hl.bind("SUPER + Escape", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-btop"'), {
        description = "Toggle btop system monitor",
    })
    hl.bind("SUPER + SHIFT + Q", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/launcherctl" sessions'), {
        description = "Open Sessions menu",
    })

    -- Keep the shared launcher compact; Launcher, Pop Launcher, and Sessions use it.
    hl.window_rule({
        name = "launcher-session",
        match = { class = "^launcher-session$" },
        float = true,
        center = true,
        size = "610 310",
        dim_around = true,
        focus_on_activate = true,
    })

    -- CLIamp, Yazi, Neovim, and btop each own a persistent compositor-managed popup.
    -- Kitty owns their processes; Hyprland owns their geometry and placement.
    for _, app in ipairs({
        { name = "launcher-cliamp", class = "^launcher-cliamp$" },
        { name = "launcher-yazi", class = "^launcher-yazi$" },
        { name = "launcher-neovim", class = "^launcher-neovim$" },
        { name = "launcher-btop", class = "^launcher-btop$" },
    }) do
        hl.window_rule({
            name = app.name,
            match = { class = app.class },
            float = true,
            center = true,
            size = "900 600",
            dim_around = true,
            focus_on_activate = true,
        })
    end
end

return M
