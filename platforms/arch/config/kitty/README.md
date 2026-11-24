# Kitty · Phosphor / Quiet Chrome

Arch Linux / Hyprland / Kitty 0.51.1 / Maple Mono NF.

A green-phosphor CRT terminal with restrained UI chrome. The background is near-black green, text is phosphor mint, and the 256-color ANSI palette keeps distinct hues with a gentle green grade. A custom post-processing shader adds scanlines, a subtle phosphor tint and edge falloff without bending or moving pixels.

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

- **Terminal content:** all 256 indices are explicitly defined. The base 16 use phosphor-friendly forest colors; the 6×6×6 cube is gently green-graded and the grayscale ramp is green-tinted.
- **Foreground/background:** phosphor mint on deep green-black.
- **Selection:** sage-phosphor highlight with dark green selected text.
- **Cursor and cursor text:** pale phosphor green with dark text; cursor trail uses the same phosphor family.
- **URLs:** soft aqua-green; **visual bell and bell border:** phosphor sage.
- **Pane borders:** thin, subdued forest-green lines.
- **Tab bar:** retained in the config but disabled with `tab_bar_style hidden`; tab colors remain defined for later re-enabling.
- **Title bars, marks and scrollbar:** explicit active/inactive colors, mark foreground/background pairs, and scrollbar handle/track colors.
- **Shader:** green phosphor tint, horizontal scanlines and subtle vignette. No curvature, barrel distortion or geometry warp.
- **Transparency:** retained with green-tinted transparent cell backgrounds.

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

The shader stack uses Kitty's bundled shader collection and event-driven pipeline groups. Disabled toggle groups are not rendered. The custom phosphor pass is static and runs continuously; it applies a mild green phosphor color grade, scanlines and edge falloff. The northern-lights background animates while the Kitty OS window is focused. The shader does not warp the terminal geometry.

## Notes

- Kitty's background opacity affects cells using the terminal's default background. Applications that paint their own opaque background can hide the desktop behind that area.
- `background_blur` only works when the Wayland compositor supports the required blur protocol.
- Shader effects are GPU work and can affect performance.
- Shells and TUIs can override ANSI colors using their own color settings. Kitty's mouse-selection colors can also be overridden by the running terminal application.
- `background_tint` only affects a configured background image; the green CRT tint on terminal content comes from the custom shader instead.
