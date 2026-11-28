local M = {}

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
    hl.bind("SUPER + E", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-yazi"'), {
        description = "Toggle Yazi",
    })
    hl.bind("SUPER + M", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-cliamp"'), {
        description = "Toggle CLIamp",
    })
    hl.bind("SUPER + N", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-neovim"'), {
        description = "Toggle Neovim",
    })
    hl.bind("SUPER + A", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-herdr"'), {
        description = "Toggle Herdr",
    })
    hl.bind("SUPER + Y", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-boxtube"'), {
        description = "Toggle BoxTube",
    })
    hl.bind("SUPER + Escape", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-btop"'), {
        description = "Toggle btop system monitor",
    })
    hl.bind("SUPER + SHIFT + Q", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/launcherctl" sessions'), {
        description = "Open Sessions menu",
    })

    -- The shared launcher, Pop Launcher, and Sessions window stays separate.
    hl.window_rule({
        name = "launcher-session",
        match = { class = "^launcher-session$" },
        float = true,
        center = true,
        size = "610 310",
        dim_around = true,
        focus_on_activate = true,
    })

    -- Independent popup geometry and appearance are controlled by
    -- config/popups.json through popupctl. Fixed-size rules here would compete
    -- with monitor-relative sizing and restore-on-show.
end

return M
