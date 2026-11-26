-- General appearance, layout behavior, and layer settings.
-- Hackerman palette: https://github.com/omacom/omarchy/tree/quattro/themes/hackerman
-- https://wiki.hypr.land/configuring/core/config-options/

hl.config({
    general = {
        gaps_in  = 1,
        gaps_out = 1,

        border_size = 1,

        col = {
            -- Official Omarchy Hackerman active-border gradient.
            active_border   = { colors = {"rgba(26a269ee)", "rgba(2ec27eee)"}, angle = 45 },
            inactive_border = "rgba(2d3450cc)",
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps.
        resize_on_border = true,

        -- https://wiki.hypr.land/configuring/extra/tearing/
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2,

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee080910,
        },

        blur = {
            enabled  = true,
            size     = 3,
            passes   = 1,
            vibrancy = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    scrolling = {
        fullscreen_on_one_column = true,
    },

    misc = {
        force_default_wallpaper = -1,
        disable_hyprland_logo = true,
    },

    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },
})
