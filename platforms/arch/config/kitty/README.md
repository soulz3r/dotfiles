# Kitty · Phosphor Motion

Arch Linux / Hyprland / Kitty 0.51.1 / Maple Mono NF.

A muted forest terminal theme: deep charcoal-green background, softened sage foreground, and restrained moss, aqua, ochre and rose accents. The visual system keeps text crisp and uses event-driven shaders only for restrained text, cursor and pane-focus animations.

## Visual direction

- **Screen:** deep green-black with a pale phosphor-green default foreground.
- **ANSI colors:** a deliberate 16-color palette inspired by Everforest's dark natural hues; Kitty generates the extended palette semantically for 256-color applications.
- **Text:** the default foreground is muted sage rather than bright mint. Applications that mark text as faint are dimmed further with `dim_opacity 0.52`. Selected accent glyphs receive a very small brightness pulse while a command runs. No bloom, blur, pixel displacement or neighboring-pixel sampling.
- **Comments:** Kitty cannot detect programming-language comments. Their exact color is controlled by the editor or syntax highlighter; `dim_opacity` only affects text explicitly emitted with the terminal's faint attribute.
- **Cursor:** Kitty's cursor trail is smoothed with an effect applied only to the trail geometry.
- **Pane focus:** a thin border highlight briefly appears when a Kitty pane or tab gains focus. Inactive content is not dimmed.
- **Chrome:** subdued green pane borders, hidden tab bar, no permanent scrollbar, compact margins and generous text padding.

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
