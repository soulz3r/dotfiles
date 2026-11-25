-- Programs launched when the Hyprland session starts.

local programs = require("modules.programs")
local wallpaper = os.getenv("HOME") .. "/.config/hypr/assets/gif"

hl.on("hyprland.start", function()
    hl.exec_cmd(
        'if command -v mpvpaper-rs >/dev/null 2>&1 && [ -r "' .. wallpaper .. '" ]; then ' ..
        'mpvpaper-rs -f -o="--loop --no-audio" ALL "' .. wallpaper .. '"; ' ..
        'else printf "%s\\n" "Hyprland wallpaper: mpvpaper-rs or ~/.config/hypr/assets/gif not found" >&2; fi'
    )

    -- Start the launcher hidden on its special workspace so the keybind only
    -- needs to toggle visibility; it never spawns duplicate Kitty windows.
    hl.exec_cmd(programs.menu)
end)
