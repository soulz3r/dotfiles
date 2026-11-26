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
--     match = { namespace = "^no-anim-overlay$" },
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

-- Spotify remains a separate special-workspace popup.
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

-- Zen windows use the same floating dimensions as the launcher session.
-- The Yazi opener creates a separate private Zen window for the selected file.
hl.window_rule({
    name = "zen-file-popup",
    match = { class = "^(zen|Zen)$" },
    float = true,
    center = true,
    size = "900 600",
    dim_around = true,
    focus_on_activate = true,
})
