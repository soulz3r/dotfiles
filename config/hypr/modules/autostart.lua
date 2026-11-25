-- Programs launched when the Hyprland session starts.
-- https://wiki.hypr.land/configuring/core/autostart/

local wallpaper = '$HOME/.config/hypr/assets/gif'

hl.on("hyprland.start", function()
    hl.exec_cmd(
        'if command -v mpvpaper-rs >/dev/null 2>&1 && [ -r "' .. wallpaper .. '" ]; then ' ..
        'mpvpaper-rs -f -o="--loop --no-audio" ALL "' .. wallpaper .. '"; ' ..
        'else notify-send "Hyprland" "Wallpaper player or GIF not found"; fi'
    )
end)
