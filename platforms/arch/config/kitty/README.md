# Kitty · Phosphor Overdrive

Arch Linux / Hyprland / Kitty 0.51.1 / Maple Mono NF.

A deliberately maximal neon-phosphor terminal: full 256-color palette, visible powerline tabs, colored pane borders, a persistent scrollbar, glass transparency, scanlines, animated ambience, mouse effects, pane transitions, bell feedback and particle cursor trails.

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

## Visual system

- Neon mint, acid green, cyan, electric blue, violet, magenta, coral and amber.
- Explicit colors 0 through 255.
- Colored cursor, selection, URL, marks, borders, tabs, title bars, scrollbar, progress bar and visual bell.
- Powerline tab bar with index/title formatting and a visible new-tab button.
- Always-visible colored scrollbar and top progress indicator.
- 82% background opacity, dynamic opacity and Wayland background blur where supported.
- No CRT curvature or geometry warp.

## Notes

- Kitty's background opacity affects cells using the terminal's default background. Applications that paint their own opaque background can hide the desktop behind that area.
- `background_blur` only works when the Wayland compositor supports the required blur protocol.
- Shader effects are GPU work. This configuration intentionally favors visual density over battery life and low GPU usage.
- Shells and TUIs can override some ANSI colors using their own color settings.
