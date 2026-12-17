-- Programs launched when the Hyprland session starts.

local wallpaper = os.getenv("HOME") .. "/.config/hypr/assets/gif.gif"

hl.on("hyprland.start", function()
	hl.exec_cmd("hypridle")
	hl.exec_cmd('waybar -c "$HOME/.config/waybar/config.json" -s "$HOME/.config/waybar/style.css" >/dev/null 2>&1 &')

	hl.exec_cmd(
		'if command -v mpvpaper-rs >/dev/null 2>&1 && [ -r "'
			.. wallpaper
			.. '" ]; then '
			.. 'mpvpaper-rs -f -o="--loop --no-audio" ALL "'
			.. wallpaper
			.. '"; '
			.. 'else printf "%s\\n" "Hyprland wallpaper: mpvpaper-rs or ~/.config/hypr/assets/gif.gif not found" >&2; fi'
	)
end)
