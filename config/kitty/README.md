# Kitty · Hackerman

Kitty is the desktop terminal for the Arch Linux + Hyprland setup. It is
intentionally not part of the Termux installation.

## Active configuration

- `kitty.conf`: main terminal settings, font, rendering, shaders, keymaps,
  opacity, scrolling, and window behavior.
- `hackerman.conf`: active color palette and terminal ANSI colors.
- `tab_bar.py`: custom tab bar helper.
- `shaders/`: restrained phosphor cursor and text effects.
- Pixie Dust cursor particles are an optional toggle in the active shader pipeline.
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

## Pixie Dust cursor trail

Pixie Dust is an optional effect in the active phosphor pipeline. It is
disabled by default and can be toggled per Kitty OS window with:

- `Ctrl+Shift+Alt+P`: toggle Pixie Dust on or off.

The pipeline uses Kitty's bundled `cursor-trail-particles` shader with
`MODE 2` (Pixie Dust), alongside the normal cursor trail. The shader name
`cursor-trail-pixiedust` is a ready-made pipeline name, not the name of the
underlying shader. The previous configuration incorrectly used it as a
shader, which caused the entire custom shader pipeline to fail to load.

The existing phosphor motion, text pulse, focus highlight, and cursor motion
smoothing remain active. Particles use Kitty's cursor-trail color from
`hackerman.conf` (`#82FB9C`). Kitty 0.50.0 or newer is required for the
bundled particle shader; this configuration targets Kitty 0.51.1.

Reload with `Ctrl+Shift+F12`. The particle effect appears when the cursor
moves enough to trigger the configured cursor trail.
