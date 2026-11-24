# Kitty · Phosphor CRT

Arch Linux / Hyprland configuration for Kitty 0.51.1.

A flat-screen, green-phosphor terminal with a full-color ANSI palette, smooth interaction effects, and no curvature or screen warp. Uses Kitty's bundled shaders and Maple Mono NF.

## Install

From the dotfiles repository root:

```sh
ln -sf ~/Projects/dotfiles/platforms/arch/config/kitty/ ~/.config/
```

This creates `~/.config/kitty` as a symlink to this directory. Adjust the source path if your repository clone lives elsewhere.

## Effects and controls

| Shortcut / event | Effect |
| --- | --- |
| Ctrl+Shift+F8 | Toggle animated Matrix ambience |
| Ctrl+Shift+F9 | Toggle mouse spotlight |
| Mouse left-click | Brief pond ripple |
| Switch Kitty panes | Brief focus highlight |
| Move terminal cursor | Motion-blurred cursor trail |
| Ctrl+Shift+F12 | Reload Kitty configuration |

Matrix ambience and spotlight are off by default. Ripple, focus highlight, and cursor trail are event-driven.

## Smooth scrolling

- `pixel_scroll yes` enables sub-line scrolling on high-precision devices.
- `momentum_scroll 0.92` configures inertial finger scrolling on Wayland.
- `wheel_scroll_multiplier` controls mouse-wheel speed.
- `scroll_line_up smooth` and `scroll_line_down smooth` animate keyboard scrollback.

Momentum scrolling applies to touch/finger devices on Wayland; it does not make a conventional mouse wheel inertial.

## Palette and rendering

- Green phosphor foreground on a deep green-black background.
- Distinct ANSI red, orange, yellow, green, cyan, blue, violet, and magenta.
- Transparency, cursor trail, and color-matched borders.
- No CRT curvature, barrel distortion, or geometry warp.

The pipeline uses shaders bundled with Kitty. It does not depend on the Minmax Neovim theme or download external shader code.

## Requirements

- Kitty 0.51.1
- Maple Mono NF
- Arch Linux / Wayland (Hyprland)
