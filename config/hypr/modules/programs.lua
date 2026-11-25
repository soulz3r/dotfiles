-- Applications used by keybindings and other modules.

return {
    terminal    = "kitty",
    fileManager = "dolphin",
    menu        = "kitty --class=fzf-app-launcher --override initial_window_width=560 --override initial_window_height=320 --override remember_window_size=no --override window_padding_width=4 --override background_opacity=0.78 --override hide_window_decorations=yes --override window_border_width=0 --override close_on_child_death=yes bash -c 'bash \"$HOME/.config/hypr/scripts/app-launcher.sh\" || { printf \"\\nLauncher failed. Press Enter to close.\"; read -r; }'",
}
