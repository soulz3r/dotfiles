# Kitty · minmax.nvim Phosphor

Arch Linux / Hyprland / Kitty 0.51.1 / Maple Mono NF.

This is a direct Kitty port of the Phosphor variant in
`lua/minmax/theme.lua`, using the existing terminal palette from
`ports/wezterm/minmax-phosphor.toml` as the authority for ANSI and
indexed colors. The theme is green-dominant by design: the traditional
blue, magenta and cyan ANSI slots are deliberately remapped to green,
sage and mint shades.

The separate Termux Launcher palette adds Material-style surface and
container colors. Those are not extra syntax colors, so they are mapped
to Kitty's background, transparency, border and mark settings instead
of being inserted into ANSI slots.

## Core editor palette

| Source name | Hex | Meaning in minmax.nvim |
| --- | --- | --- |
| black | `#090d08` | Background and dark text on bright UI surfaces |
| fg | `#9acb78` | Normal text, identifiers, general editor foreground |
| bright | `#c4e6a0` | Cursor, functions, important declarations and selected text |
| mid | `#79a85b` | Types, structures, labels, directories and secondary UI |
| dim | `#58734a` | Comments, line numbers, hints and inactive text |
| muted | `#344b32` | Separators, end-of-buffer, whitespace and quiet surfaces |
| accent | `#d6a45d` | Constants, numbers, operators, search and emphasis |
| accent_bright | `#efc477` | Booleans, active search, special characters and TODOs |
| string | `#b6bd78` | Strings and character literals |
| red | `#d97968` | Errors, deleted content and error diagnostics |

## Terminal ANSI palette

These are copied exactly from the existing minmax.nvim terminal port.
Some ANSI shades are intentionally distinct from the ten core editor
colors to give terminal applications a useful bright/dim hierarchy.

| Kitty index | Hex | Intended role |
| --- | --- | --- |
| color0 | `#090d08` | Black / background |
| color1 | `#d97968` | Red / errors |
| color2 | `#79a85b` | Green / primary accent |
| color3 | `#d6a45d` | Yellow / amber |
| color4 | `#58734a` | Blue slot remapped to dim moss |
| color5 | `#b6d69b` | Magenta slot remapped to pale sage |
| color6 | `#78b88a` | Cyan slot remapped to mint green |
| color7 | `#9acb78` | Default foreground |
| color8 | `#344b32` | Bright black / muted |
| color9 | `#ef9888` | Bright red |
| color10 | `#c4e6a0` | Bright green |
| color11 | `#efc477` | Bright amber |
| color12 | `#79a85b` | Bright blue slot remapped to moss |
| color13 | `#d5e8bd` | Bright magenta slot remapped to pale sage |
| color14 | `#a4d8b0` | Bright cyan slot remapped to mint |
| color15 | `#c4e6a0` | Bright foreground |

## Extra indexed colors

Indexes 16-25 are the ten semantic colors already defined by the
minmax.nvim WezTerm port:

| Index | Hex | Use |
| --- | --- | --- |
| 16 | `#090d08` | Black |
| 17 | `#9acb78` | Foreground |
| 18 | `#c4e6a0` | Bright |
| 19 | `#79a85b` | Mid |
| 20 | `#58734a` | Dim |
| 21 | `#344b32` | Muted |
| 22 | `#d6a45d` | Accent |
| 23 | `#efc477` | Bright accent |
| 24 | `#b6bd78` | String |
| 25 | `#d97968` | Red |

Indexes 26-255 are intentionally left at Kitty's fixed legacy values,
matching the minmax.nvim terminal-port documentation. No generated
semantic palette is used.

## Launcher surfaces and UI roles

The launcher port contains additional colors designed for Material-style
surfaces. Kitty has no named Material surface system, so the seven surface
shades are mapped to `transparent_background_colors`. This lets terminal
applications using those exact backgrounds inherit the matching glass
opacity without changing their foreground or ANSI colors.

| Launcher role | Hex | Kitty use |
| --- | --- | --- |
| surface_dim | `#070a06` | Transparent background slot |
| surface_container_lowest | `#060906` | Transparent background slot |
| surface_container_low | `#0c120a` | Transparent background slot |
| surface_container | `#111a0e` | Transparent background slot |
| surface_container_high | `#182315` | Transparent background slot |
| surface_container_highest | `#202d1b` | Transparent background slot |
| surface_bright | `#263522` | Transparent background slot |
| outline | `#526b46` | Inactive pane border |
| outline_variant | `#293a25` | Scrollbar track and tab margin |
| primary_container | `#24391d` | Green mark background |
| on_primary_container | `#c4e6a0` | Green mark foreground |
| tertiary_container | `#3a2b16` | Amber mark background |
| on_tertiary_container | `#efc477` | Amber mark foreground |
| error_container | `#3c1e19` | Error mark background |
| on_error_container | `#ef9888` | Error mark foreground |

The remaining launcher roles `on_surface_variant #829b72`,
`secondary_container #1a2a15` and
`on_secondary_container #b6d69b` are retained in the source palette but
have no better dedicated Kitty slot than the existing terminal-port
foreground, selection and tab colors. Those original terminal mappings
are kept intact rather than silently replaced.

## Where Kitty uses the colors

| Kitty setting | Palette role |
| --- | --- |
| `foreground` / `background` | fg / black |
| `cursor` / `cursor_text_color` / `cursor_trail_color` | bright / black |
| `selection_foreground` / `selection_background` | bright / muted |
| `url_color` | mid |
| `active_border_color` | mid |
| `inactive_border_color` | outline |
| `bell_border_color` | red |
| Active tab | black text on mid green |
| Inactive tab | dim text on muted green |
| Mark 1 / 2 / 3 | primary / tertiary / error containers |
| Scrollbar handle / track | dim / outline variant |
| Transparent backgrounds | seven launcher surface shades |

The tab bar is currently hidden, but its colors are configured so it is
ready if you enable it later.

## What Kitty cannot do

Kitty controls the terminal's default colors, ANSI palette, selection,
cursor, links, marks, borders, tabs and other terminal UI. It does not
understand C syntax or Neovim highlight groups. Functions, types, strings,
comments and diagnostics receive their semantic colors from
`minmax.nvim` inside Neovim. Other terminal programs must choose ANSI
colors themselves.

The existing shader pipeline remains deliberately restrained:
- Accent pulse is limited to green and amber glyph colors.
- Focus highlight is limited to the pane/tab border.
- Motion smoothing affects the cursor trail only.
- No full-screen glow, blur, scanlines or CRT distortion is added.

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
