local M = {}

function M.setup()
    local home = assert(os.getenv("HOME"), "HOME is not set")
    local launcher = home .. "/.config/launcher"

    hl.bind("SUPER + SPACE", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-launcher"'), {
        description = "Toggle application launcher",
    })
    hl.bind("SUPER + E", hl.dsp.exec_cmd('bash "' .. launcher .. '/bin/toggle-explorer"'), {
        description = "Toggle file Explorer",
    })

    -- Both interfaces share one managed Kitty OS window.
    hl.window_rule({
        name = "launcher-session",
        match = { class = "^launcher-session$" },
        float = true, center = true, size = "900 600",
        dim_around = true, focus_on_activate = true,
    })
end

return M
