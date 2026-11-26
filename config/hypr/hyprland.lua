-- Hyprland Lua configuration entry point.
-- Keep this file limited to loading individual configuration modules.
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

-- Optional launcher desktop integration.
local launcher = dofile(os.getenv("HOME") .. "/.config/launcher/integrations/hyprland/init.lua")
launcher.setup()

require("modules.autostart")
