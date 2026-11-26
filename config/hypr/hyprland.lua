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
-- Keep Hyprland usable when the launcher dotfile has not been installed.
local home = os.getenv("HOME")
if home then
    local launcher_path = home .. "/.config/launcher/integrations/hyprland/init.lua"
    local launcher_file = io.open(launcher_path, "r")
    if launcher_file then
        launcher_file:close()
        dofile(launcher_path).setup()
    end
end

require("modules.autostart")
