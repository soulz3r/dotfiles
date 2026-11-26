# Launcher

A self-contained Hyprland launcher and file-manager project. Its fzf and Yazi
configuration is private to these popups and does not change global settings.

## Components

- `launcher.sh`, `theme.sh`: desktop discovery, fzf UI, and app execution.
- `toggle.sh`: lifecycle for the application launcher Kitty window.
- `explorer.sh`: lifecycle for the Yazi file-manager Kitty window.
- `hyprland.lua`: this project's keybinds and floating-window rules.
- `yazi/`: private Yazi config and file openers.

The dotfiles link this directory to `~/.config/launcher` and load its Lua
module. Explorer sets `YAZI_CONFIG_HOME` to this project's `yazi/` directory,
so it never reads the normal `~/.config/yazi` configuration.

## Keybinds and lifecycle

| Key | Action |
| --- | --- |
| `SUPER + SPACE` | Toggle application launcher |
| `SUPER + E` | Toggle file manager |

The two Kitty windows use separate Hyprland classes and independent toggle
logic. Neither can close or resize the other.

### Application launcher

- Centered 560×320 floating Kitty window.
- fzf lists visible desktop applications.
- `Enter` launches the selected desktop entry detached from Kitty; fzf exits
  and the popup closes.
- `Esc` or `Ctrl-C` cancels and closes the popup.

### File manager

- Centered 900×600 floating Kitty window running Yazi with this project's config.
- `Enter` on a directory navigates into it using Yazi's normal behavior.
- `Enter` on text/source opens Neovim in the same Kitty window. Yazi is
  suspended until Neovim exits, then resumes.
- `Enter` on PDF/HTML/SVG opens a dedicated Zen private window. Yazi remains
  suspended until that exact window closes.
- `Enter` on an image displays it in the same Kitty terminal. Any key returns
  to Yazi.
- Other file types use Yazi's default opener behavior.
- `q` exits Yazi and closes its Kitty window.

## Dependencies

Kitty, fzf, Yazi, jq, Hyprland, `gtk-launch`, Neovim, Zen Browser, Bash, and
Kitty's `kitten icat`. The project does not modify global fzf or Yazi settings.
