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

	-- CLIamp and Yazi each own a persistent compositor-managed popup.
	-- Kitty owns their processes; Hyprland owns their geometry and placement.
	hl.window_rule({
		name = "launcher-cliamp",
		match = { class = "^launcher-cliamp$" },
		float = true,
		center = true,
		size = "900 600",
		dim_around = true,
		focus_on_activate = true,
	})

	hl.window_rule({
		name = "launcher-yazi",
		match = { class = "^launcher-yazi$" },
		float = true,
		center = true,
		size = "900 600",
		dim_around = true,
		focus_on_activate = true,
	})
end

return M
