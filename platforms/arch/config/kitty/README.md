# Kitty · minmax.nvim Phosphor

Arch Linux / Hyprland / Kitty 0.51.1 / Maple Mono NF.

This is a direct Kitty port of the **Phosphor palette** in
`lua/minmax/theme.lua`. The ten source colors are copied exactly:
black, foreground, bright, mid, dim, muted, amber accent,
bright amber accent, olive string, and diagnostic red.

No softened foreground substitutions, Everforest colors, or extra
hand-picked ANSI colors are mixed into the theme. The ANSI and extended
semantic slots reuse only those source colors. Kitty's
`palette_generate semantic` fills otherwise-unset 256-color slots from
the configured base palette rather than leaving the unrelated xterm cube.

## Color roles

| Role | Hex |
| --- | --- |
| Background / black | `#090d08` |
| Main foreground | `#9acb78` |
| Bright foreground / cursor | `#c4e6a0` |
| Moss / types | `#79a85b` |
| Dim / comments | `#58734a` |
| Muted / separators | `#344b32` |
| Amber / constants and operators | `#d6a45d` |
| Bright amber / booleans and search | `#efc477` |
| Olive / strings | `#b6bd78` |
| Red / errors | `#d97968` |

## Effects

- Cursor trail uses the exact bright phosphor color.
- Pane borders, scrollbar and transparent background mappings use colors
  from the same ten-color palette.
- The existing `phosphor-motion` shader pipeline is retained.
- Text remains crisp: no global glow, blur, scanlines or CRT distortion.
- Kitty cannot infer source-code syntax. Semantic colors such as comments,
  functions and types are supplied by Neovim, not guessed by terminal shaders.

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
