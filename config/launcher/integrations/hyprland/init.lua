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

    -- Yazi's Zen private window is tagged after mapping because Zen can
    -- delegate the request to its already-running browser process.
    hl.window_rule({
        name = "launcher-file-popup",
        match = { tag = "^launcher-file-popup$" },
        float = true, center = true, size = "900 600",
        dim_around = true, focus_on_activate = true,
    })

    -- The launcher uses one centered floating Kitty window.
    hl.window_rule({
        name = "launcher-session",
        match = { class = "^launcher-session$" },
        float = true, center = true, size = "560 320",
        dim_around = true, focus_on_activate = true,
    })
end

return M
