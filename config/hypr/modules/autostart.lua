-- Programs launched when the Hyprland session starts.
-- https://wiki.hypr.land/configuring/core/autostart/

local wallpaper = os.getenv("HOME") .. "/Pictures/Wallpapers/coding.gif"

hl.on("hyprland.start", function()
    hl.exec_cmd(
        "mpvpaper-rs -o='--loop --no-audio' ALL " .. string.format("%q", wallpaper)
    )
end)
