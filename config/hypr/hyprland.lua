-- Hyprland Lua configuration entry point.
-- Keep this file limited to loading the individual configuration modules.

require("modules.monitors")
require("modules.programs")
require("modules.environment")
require("modules.permissions")
require("modules.appearance")
require("modules.animations")
require("modules.input")
require("modules.gestures")
require("modules.devices")
require("modules.workspace_rules")
require("modules.window_rules")
require("modules.keybinds")

-- Launcher-owned keybinds, popup rules, scripts, and Yazi configuration.
local launcher = dofile(os.getenv("HOME") .. "/.config/launcher/hyprland.lua")
launcher.setup()

require("modules.autostart")
