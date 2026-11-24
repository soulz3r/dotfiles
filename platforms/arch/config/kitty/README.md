# Kitty · Phosphor

Arch Linux / Hyprland / Kitty 0.51.1 / Maple Mono NF.

A dark green phosphor terminal with a full-color ANSI palette. This is the clean baseline: the existing color system and terminal styling are preserved, while all custom shader effects and pipeline files are removed.

## Visual direction

- **Screen:** deep green-black with a pale phosphor-green default foreground.
- **ANSI colors:** vivid, distinct xterm 256-color spectrum.
- **Text:** crisp, unprocessed terminal glyphs. No bloom, blur, scanlines, overlays, or shader-based color changes.
- **Cursor:** Kitty's native blinking block and built-in cursor trail.
- **Chrome:** subdued green pane borders, hidden tab bar, no permanent scrollbar, compact margins and generous text padding.

## Animation baseline

- Cursor movement uses Kitty's native `cursor_trail`, `cursor_trail_decay`, and `cursor_trail_color` options.
- Cursor blinking is controlled by `cursor_blink_interval`.
- Text blinking can be requested by terminal applications using ANSI blink attributes; Kitty does not provide a general-purpose shader-free animation system for arbitrary glyphs.
- Kitty window/pane focus changes are exposed as events to its custom-shader system. For actual window transition animations without terminal shaders, use the Hyprland compositor.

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

Reload Kitty with `Ctrl+Shift+F12`, or fully restart it after updating the config.

## Notes

- Shells and TUIs can override ANSI colors using their own theme settings.
- Window transition animations are compositor behavior, not a native Kitty terminal setting.
