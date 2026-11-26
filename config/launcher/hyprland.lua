local M = {}

function M.setup()
    local home = assert(os.getenv("HOME"), "HOME is not set")
    local dir = home .. "/.config/launcher"

    hl.bind("SUPER + SPACE", hl.dsp.exec_cmd('bash "' .. dir .. '/toggle.sh"'), {
        description = "Toggle application launcher",
    })
    hl.bind("SUPER + E", hl.dsp.exec_cmd('bash "' .. dir .. '/explorer.sh"'), {
        description = "Toggle file manager",
    })

    hl.window_rule({
        name = "launcher-popup",
        match = { class = "^fzf-app-launcher$" },
        float = true, center = true, size = "560 320",
        dim_around = true, focus_on_activate = true,
    })
    hl.window_rule({
        name = "explorer-popup",
        match = { class = "^explorer$" },
        float = true, center = true, size = "900 600",
        dim_around = true, focus_on_activate = true,
    })
end

return M
