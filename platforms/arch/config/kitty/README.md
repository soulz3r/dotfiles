# Kitty · Phosphor / Quiet Chrome

Arch Linux / Hyprland / Kitty 0.51.1 / Maple Mono NF.

A soft Everforest-inspired terminal palette with restrained UI chrome. Terminal output uses muted pastel ANSI colors and warm mint text; borders, selection, cursor, URLs, bells, marks, title-bar colors and scrollbar states all have explicit colors.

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

- **Terminal content:** all 256 color indices remain explicitly defined; the base 16 and extended palette use softer, lower-saturation tones.
- **Selection:** muted sage-green background with a readable warm-dark foreground.
- **Cursor:** soft ochre cursor with matching dark cursor text.
- **URLs:** muted aqua; **visual bell and bell border:** soft coral.
- **Pane borders:** thin 1pt muted green-grey lines.
- **Tab bar:** retained in the config but disabled with `tab_bar_style hidden`; tab colors and layout settings remain ready if you re-enable it.
- **Title bars, marks and scrollbar:** each has explicit muted colors, including separate active/inactive and handle/track colors.
- **No rainbow chrome:** no neon borders, bright title bars, or visible tab backgrounds.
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
