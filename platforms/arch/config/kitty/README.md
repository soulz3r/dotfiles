# Kitty · Phosphor CRT

Arch Linux / Hyprland configuration for Kitty 0.51.1.

A green-phosphor terminal with a full-color ANSI palette, subtle horizontal scanlines, and modern event-driven effects. The scanline shader only changes brightness by row: it does **not** curve, warp, or shift the screen. The terminal theme is self-contained and independent of the Neovim colorscheme.

## Install

From the dotfiles repository root:

```sh
# Back up an existing Kitty config directory before replacing it.
mv ~/.config/kitty ~/.config/kitty.bak

ln -sf ~/Projects/dotfiles/platforms/arch/config/kitty/ ~/.config/
```

The symlink makes `~/.config/kitty` point directly into this repository. Adjust the source path if your clone lives elsewhere.

## Effects and controls

| Shortcut / event | Effect |
| --- | --- |
| Ctrl+Shift+F8 | Toggle mouse spotlight |
| Ctrl+Shift+F9 | Toggle animated Matrix ambience |
| Ctrl+Shift+Alt+Up / Down | Increase / decrease transparency |
| Ctrl+Shift+Alt+0 | Reset opacity to 0.90 |
| Mouse left-click | Brief pond ripple |
| Switch Kitty panes | Brief focus highlight |
| Move terminal cursor | Motion-blurred cursor trail |
| Ctrl+Shift+F12 | Reload Kitty configuration |

Matrix ambience and spotlight are off by default. Ripple, focus highlight, and cursor trail are event-driven. The scanline pass is static and redraws only when terminal content changes.

## Smooth scrolling

- `pixel_scroll yes` enables sub-line scrolling on high-precision devices.
- `momentum_scroll 0.96` configures inertial finger scrolling on Wayland.
- `wheel_scroll_multiplier 2.0` controls mouse-wheel speed.
- `scroll_line_up smooth` and `scroll_line_down smooth` animate keyboard scrollback.

Momentum scrolling applies to touch/finger devices on Wayland; it does not make a conventional mouse wheel inertial.

## Palette and rendering

- Green phosphor foreground on a deep green-black background.
- Distinct ANSI red, orange, yellow, green, cyan, blue, violet, and magenta.
- 10% window transparency by default, with live opacity controls.
- Motion-blurred phosphor-green cursor trail.
- Static scanlines plus event-driven spotlight, Matrix ambience, click ripple, and pane-focus highlight shaders.
- No CRT curvature, barrel distortion, or geometry warp.

Kitty transparency is enabled in the terminal config. If you also want a blurred wallpaper behind Kitty, configure blur in Hyprland; that part belongs to the compositor, not Kitty's shader pipeline.

## Requirements

- Kitty 0.51.1
- Maple Mono NF
- Arch Linux / Wayland (Hyprland)
