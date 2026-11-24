# Kitty · Phosphor Motion

Arch Linux / Hyprland / Kitty 0.51.1 / Maple Mono NF.

A Kitty port of the actual `minmax.nvim` Phosphor palette: deep green-black background, softened sage default text, moss-green structure, amber accents, olive strings and restrained red diagnostics. It preserves the palette's distinct color roles instead of converting every ANSI color to green. Event-driven shaders remain limited to text, cursor and pane-focus animation.

## Visual direction

- **Screen:** deep green-black with a pale phosphor-green default foreground.
- **ANSI colors:** the dedicated `minmax-phosphor.conf` port keeps the original 16-color roles and uses Kitty's `palette_generate semantic` for unset 256-color entries. This prevents the default xterm cube from injecting an unrelated palette.
- **Text:** default terminal text is a softened version of the theme foreground (`#91b879`). The original Phosphor palette remains intact for ANSI colors and accents. Applications that mark text as faint are dimmed with `dim_opacity 0.52`.
- **Comments:** Neovim's `minmax.nvim` assigns comments the dedicated deeper green (`#58734a`), so comments are visibly quieter than normal text. Kitty itself cannot infer comment syntax in arbitrary terminal output.
- **Cursor:** Kitty's cursor trail is smoothed with an effect applied only to the trail geometry.
- **Pane focus:** a thin border highlight briefly appears when a Kitty pane or tab gains focus. Inactive content is not dimmed.
- **Chrome:** subdued green pane borders, matching phosphor cursor trail, forest-tinted transparency and scrollbar colors, hidden tab bar, no permanent scrollbar, compact margins and generous text padding.

## Animation events

| Trigger | Effect |
| --- | --- |
| Command starts / finishes | Accent glyph pulse starts / stops |
| Kitty pane gains focus | Thin border highlight fades out |
| Tab changes | Thin border highlight fades out |
| Cursor moves | Smooth cursor trail |

The pipeline has three groups. Each group is event-driven, and the focus highlight uses Kitty's built-in `focus-highlight` shader with inactive dimming disabled.

## Important limitations

- Kitty shaders process rendered pixels. They can select glyphs by color, but cannot identify C keywords, functions, variables or other semantic token types by themselves.
- The text pulse changes brightness by at most 3.5%; it does not add glow or blur. Kitty's `dim_opacity` affects faint terminal text, not semantic source-code comments.
- Pane and tab focus animations happen inside Kitty. Switching separate desktop windows is controlled by Hyprland, not Kitty.
- Shell integration is required for command-start and command-finish events.
- Shader compilation and GPU rendering must be checked on the target system.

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

Reload with `Ctrl+Shift+F12`. Fully restart Kitty after changing shader files.
