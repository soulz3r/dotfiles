-- General appearance, layout behavior, and layer settings.
-- Koda monochrome desktop palette, adapted from SalarAlo/dotfiles.
-- https://wiki.hypr.land/configuring/core/config-options/

hl.config({
	general = {
		gaps_in = 1,
		gaps_out = 1,

		border_size = 1,

		col = {
			-- Official Omarchy Hackerman active-border gradient.
			active_border = { colors = { "rgba(ffffffff)", "rgba(ffffffff)" }, angle = 45 },
			inactive_border = "rgba(00000000)",
		},

		-- Set to true to enable resizing windows by clicking and dragging on borders and gaps.
		resize_on_border = true,

		-- https://wiki.hypr.land/configuring/extra/tearing/
		allow_tearing = false,

		layout = "dwindle",
	},

	decoration = {
		rounding = 5,
		rounding_power = 2,

		active_opacity = 1.0,
		inactive_opacity = 0.98,

		shadow = {
			enabled = false,
		},

		blur = {
			enabled = false,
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
