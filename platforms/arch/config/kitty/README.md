# Kitty · Phosphor / Quiet Chrome

Arch Linux / Hyprland / Kitty 0.51.1 / Maple Mono NF.

A vivid phosphor terminal with deliberately quiet UI chrome. The terminal itself keeps its saturated 256-color palette and bright green-mint phosphor text; borders, tabs, title bars and scrollbar use muted dark greens so the content carries the color.

## Install correctly

Run from the dotfiles repository root. This replaces the old Kitty config directory with a direct symlink to this repository:

```sh
if [ -e "$HOME/.config/kitty" ] && [ ! -L "$HOME/.config/kitty" ]; then
    mv "$HOME/.config/kitty" "$HOME/.config/kitty.backup"
fi
ln -sfnT "$HOME/Projects/dotfiles/platforms/arch/config/kitty" "$HOME/.config/kitty"
```

Check that it is actually linked:

```sh
readlink -f ~/.config/kitty
kitty --debug-config
```

The expected path is `~/Projects/dotfiles/platforms/arch/config/kitty`.

## Visual direction

- **Terminal content:** vivid, saturated ANSI palette (all 256 indices remain defined), bright phosphor-green foreground and near-black green background.
- **Selection and cursor:** bright acid green, intentionally high contrast.
- **Pane borders:** thin 1pt lines in muted forest green.
- **Tabs and title bars:** flat dark-green surfaces with subdued labels; active tab gets a restrained mint accent.
- **Scrollbar:** dim green handle and nearly invisible track.
- **No rainbow chrome:** no magenta borders, bright title bars, or colorful tab backgrounds.
- **Transparency and shaders:** retained, including scanlines and animated shader effects.
- **No CRT curvature or geometry warp.**

## Effects

| Shortcut / event | Effect |
| --- | --- |
| Ctrl+Shift+F8 | Toggle mouse spotlight |
| Ctrl+Shift+F9 | Toggle Matrix rain |
| Ctrl+Shift+F10 | Toggle cursor torpedo wake |
| Ctrl+Shift+F11 | Toggle fireworks |
| Ctrl+Shift+Alt+F8 | Toggle liquid/water ambience |
| Ctrl+Shift+Alt+F9 | Toggle cursor flame |
| Ctrl+Shift+Alt+F10 | Toggle cursor lightning |
| Ctrl+Shift+Alt+F11 | Toggle cursor pixie particles |
| Ctrl+Shift+Alt+F12 | Toggle cursor railgun particles |
| Mouse click | Pond ripple |
| Pane focus change | Tab-change + focus pulse |
| BEL event | Randomized screen shake |
| Cursor movement | Motion blur and enabled particle layers |
| Kitty focused | Animated northern-lights ambience |
| Ctrl+Shift+F12 | Reload Kitty config |

The shader stack uses Kitty's bundled shader collection and event-driven pipeline groups. Disabled toggle groups are not rendered. The scanline pass is static; the northern-lights background animates while the Kitty OS window is focused.

## Notes

- Kitty's background opacity affects cells using the terminal's default background. Applications that paint their own opaque background can hide the desktop behind that area.
- `background_blur` only works when the Wayland compositor supports the required blur protocol.
- Shader effects are GPU work and can affect performance.
- Shells and TUIs can override ANSI colors using their own color settings.
