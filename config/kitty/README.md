# Kitty · Minmax Phosphor

Kitty is the desktop terminal for the Arch Linux + Hyprland and FreeBSD + X11
profiles. It is intentionally not part of the Termux installation.

## Active configuration

- `kitty.conf`: main terminal settings, font, rendering, shaders, keymaps,
  opacity, scrolling, and window behavior.
- `minmax-phosphor.conf`: active Minmax Phosphor palette and terminal ANSI colors.
- `koda.conf`: preserved alternate Koda palette.
- `hackerman.conf`: preserved alternate Hackerman palette.
- `tab_bar.py`: custom tab bar helper.
- `shaders/`: cursor and text effects. Linux loads the custom shader config;
  the FreeBSD package keeps custom shaders disabled unless built with that option.

The active Kitty palette is Minmax Phosphor, kept in sync with
[`soulz3r/minmax.nvim`](https://github.com/soulz3r/minmax.nvim). Koda and Hackerman
remain available as alternate include files.

## Launcher integration

The launcher starts Kitty with its own additional
`config/launcher/kitty.conf`. That file only adjusts the managed launcher's
tab bar and inherits the main font, palette, shaders, and rendering settings.

## Install and validate

From the repository root on Arch Linux or FreeBSD after Kitty is installed:

```sh
./install l
kitty --debug-config
```

Reload the configuration with `Ctrl+Shift+F12`. Fully restart Kitty after
changing shader files.

Termux uses its own native color configuration at
`config/termux/colors.properties`; Kitty is not required or installed there.
