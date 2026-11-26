# Kitty · Hackerman

Kitty is the desktop terminal for the Arch Linux + Hyprland setup. It is
intentionally not part of the Termux installation.

## Active configuration

- `kitty.conf`: main terminal settings, font, rendering, shaders, keymaps,
  opacity, scrolling, and window behavior.
- `hackerman.conf`: active color palette and terminal ANSI colors.
- `tab_bar.py`: custom tab bar helper.
- `shaders/`: restrained phosphor cursor and text effects.
- `minmax-phosphor.conf`: optional alternate Minmax palette; it is not
  included by the active configuration.

The main config includes `hackerman.conf`. The canonical Hackerman palette is
`config/theme/hackerman/colors.toml`; the Kitty values are its terminal
mapping. The same palette is used by the Termux color file, Fastfetch,
Neovim, and the desktop launcher where applicable.

## Launcher integration

The launcher starts Kitty with its own additional
`config/launcher/kitty.conf`. That file only adjusts the managed launcher's
tab bar. It uses Hackerman colors and inherits the main font, palette,
shaders, and rendering settings. No global Kitty configuration is changed
for the launcher.

## Install and validate

From the repository root on Arch Linux:

```sh
./install l
kitty --debug-config
```

Reload the configuration with `Ctrl+Shift+F12`. Fully restart Kitty after
changing shader files.

Termux uses its own native color configuration at
`config/termux/colors.properties`; Kitty is not required or installed there.
