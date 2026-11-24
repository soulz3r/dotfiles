# Kitty · Green Phosphor / Full Spectrum

Arch Linux / Hyprland / Kitty 0.51.1 / Maple Mono NF.

A dark green phosphor terminal with a deliberately full-color ANSI spectrum. The foreground and cursor carry the P1-green identity; syntax colors stay distinct instead of being pushed through a muddy green filter. Window chrome is quiet, while optional shader effects provide the animated side of the setup.

## Visual direction

- **Screen:** deep green-black with a pale phosphor-green default foreground.
- **ANSI colors:** standard xterm 256-color spectrum with a curated, vivid base 16.
- **CRT treatment:** subtle phosphor bias, fine scanlines, edge falloff and selective neon bloom. Only saturated green, cyan and amber accents glow; pale default text, white, gray, red, blue and purple stay crisp. No curvature, barrel distortion or pixel movement.
- **Chrome:** subdued green pane borders, hidden tab bar, no permanent scrollbar, compact margins and generous text padding.
- **Transparency:** retained for the glass-like desktop integration. Text bloom is highlight-only and samples Kitty's original frame, so it does not require an opaque multi-pass pipeline.

## Effects

| Shortcut / event | Effect |
| --- | --- |
| Ctrl+Shift+Alt+F7 | Toggle neon background grid and scan sweep |
| Ctrl+Shift+F8 | Toggle mouse spotlight |
| Ctrl+Shift+F9 | Toggle Matrix rain |
| Ctrl+Shift+F10 | Toggle northern-lights ambience |
| Ctrl+Shift+F11 | Toggle fireworks |
| Ctrl+Shift+Alt+F8 | Toggle pixel-stable water caustics overlay |
| Ctrl+Shift+Alt+F9 | Toggle cursor flame |
| Ctrl+Shift+Alt+F10 | Toggle cursor lightning |
| Ctrl+Shift+Alt+F11 | Toggle cursor pixie particles |
| Ctrl+Shift+Alt+F12 | Toggle cursor railgun particles |
| Mouse click | Pond ripple |
| Pane focus change | Tab-change + dual holographic scan sweeps, glowing corner brackets and edge glints |
| Command running | Live cyan-green pane rails, corner markers and scan sweep |
| BEL event | Randomized screen shake |
| Cursor movement | Motion blur and enabled particle layers |

The default screen stays calm and readable. Accent bloom is always on but hue-filtered; the neon grid and large animated effects are opt-in. The command HUD runs only between command-start and command-finish events.

## Install

From the dotfiles repository root:

```sh
if [ -e "$HOME/.config/kitty" ] && [ ! -L "$HOME/.config/kitty" ]; then
    mv "$HOME/.config/kitty" "$HOME/.config/kitty.backup"
fi
ln -sfnT "$HOME/Projects/dotfiles/platforms/arch/config/kitty" "$HOME/.config/kitty"
readlink -f ~/.config/kitty
kitty --debug-config
```

Reload Kitty with `Ctrl+Shift+F12`.

## Notes

- Kitty's background opacity affects cells using the terminal's default background. Applications that paint their own opaque backgrounds can hide desktop transparency.
- `background_blur` requires compositor support for the relevant Wayland blur protocol.
- Shader compilation and rendering still need to be verified on the target GPU.
- Shells and TUIs can override ANSI colors using their own theme settings.
