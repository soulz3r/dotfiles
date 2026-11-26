-- Window and layer rules.
-- https://wiki.hypr.land/configuring/core/rules/

-- Ignore maximize requests from all applications.
local suppressMaximizeRule = hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

-- Fix some dragging issues with XWayland.
hl.window_rule({
    name = "fix-xwayland-drags",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },
    no_focus = true,
})

-- Example layer rule:
-- local overlayLayerRule = hl.layer_rule({
--     name = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run window rule.
hl.window_rule({
    name = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move = "20 monitor_h-120",
    float = true,
})

-- Keep the fzf application launcher as a floating terminal window.
hl.window_rule({
    name = "float-fzf-app-launcher",
    match = { class = "^fzf-app-launcher$" },
    float = true,
})

-- Keep Spotify as a centered, toggleable popup on its own special workspace.
hl.window_rule({
    name = "spotify-popup",
    match = { class = "^(Spotify|spotify)$" },
    workspace = "special:spotify",
    float = true,
    center = true,
    size = "900 600",
    dim_around = true,
    focus_on_activate = true,
})

-- Keep the Yazi Explorer as a floating terminal window.
hl.window_rule({
    name = "float-explorer",
    match = { class = "^explorer$" },
    float = true,
})

-- Show Zen Browser as a centered popup above the Yazi Explorer.
hl.window_rule({
    name = "float-zen-browser",
    match = { class = ".*[Zz]en.*" },
    float = true,
    center = true,
    size = "900 600",
    dim_around = true,
    focus_on_activate = true,
})
