# Kitty · Text-First Phosphor

Arch Linux / Hyprland / Kitty 0.51.1 / Maple Mono NF.

A dark green phosphor terminal with a full-color ANSI palette. The shader pipeline is intentionally text-first: selective glow for chosen accent glyphs, a restrained animated pulse during command activity, and a smooth cursor trail. It avoids decorative screen overlays and keeps ordinary text sharp.

## Visual direction

- **Screen:** deep green-black with a pale phosphor-green default foreground.
- **ANSI colors:** vivid, distinct xterm 256-color spectrum.
- **Selective glow:** only saturated green, cyan and amber glyph colors bloom. Pale default text, white, gray, red, blue and purple remain crisp.
- **Text animation:** selected accent-colored glyphs gently pulse while a command runs. This requires Kitty shell integration.
- **Cursor:** smooth motion blur follows the actual text cursor.
- **Chrome:** subdued green pane borders, hidden tab bar, no permanent scrollbar, compact margins and generous text padding.
- **Geometry:** no curvature, barrel distortion, screen shake, background grid, HUD, or pixel displacement.

## Effects

| Shortcut / event | Effect |
| --- | --- |
| Ctrl+Shift+F8 | Briefly pulse selected green, cyan and amber glyphs |
| Command running | Subtle pulse on selected accent-colored glyphs |
| Cursor movement | Smooth cursor-trail motion blur |

The pipeline contains four groups, comfortably below Kitty's 16-group limit. The always-on bloom is selective and static; animated passes run only when their matching event is active.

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

Reload Kitty with `Ctrl+Shift+F12`. If shader files changed, fully close and reopen Kitty.

## Notes

- Kitty custom shaders process the final rendered frame. They can target pixels by color, but cannot inherently know whether a colored pixel belongs to a particular programming-language token. The selective effects therefore use the glyph's rendered color as their filter.
- Shell integration is required for command-start and command-finish events.
- Shader compilation and rendering must be verified on the target GPU.
- Shells and TUIs can override ANSI colors using their own theme settings.
