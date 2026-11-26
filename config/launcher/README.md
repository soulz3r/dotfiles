# Application Launcher

The application launcher is self-contained in this directory.

- `toggle.sh`: opens or closes the dedicated Kitty popup.
- `launcher.sh`: discovers desktop applications, presents them in fzf, and launches the selection.
- `theme.sh`: launcher-specific fzf appearance and layout.

The launcher intentionally does not modify global `FZF_DEFAULT_OPTS` or shell fzf configuration.

## Dependencies

- Kitty
- fzf
- jq is not used by the launcher itself
- GTK desktop entry support (`gtk-launch`)
- standard shell utilities: Bash, find, awk, sort, setsid

Hyprland only owns the SUPER+SPACE keybind and the floating-window rule. Explorer and Spotify remain separate.
