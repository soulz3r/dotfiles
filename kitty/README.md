# dotfiles

Cross-platform dotfiles.

## Kitty: Phosphor CRT

A flat-screen, green-phosphor Kitty setup with a full-color ANSI palette and modern interaction effects.

### Install

Copy the Kitty configuration and shader pipeline into your Kitty config directory:

```sh
mkdir -p ~/.config/kitty/shaders
cp kitty/kitty.conf ~/.config/kitty/kitty.conf
cp kitty/shaders/phosphor-crt.pipeline ~/.config/kitty/shaders/phosphor-crt.pipeline
```

The configuration expects Kitty 0.51.1 and Maple Mono NF.

### Visual direction

- Green phosphor foreground and dark green-black background.
- Full distinct ANSI colors: red, orange, yellow, green, cyan, blue, violet and magenta.
- No CRT curvature, warping, or barrel distortion.
- Transparency, subtle cursor trail, and color-matched borders.

### Effects and controls

| Shortcut | Effect |
| --- | --- |
| Ctrl+Shift+F8 | Toggle animated Matrix ambience |
| Ctrl+Shift+F9 | Toggle mouse spotlight |
| Mouse left-click | Brief pond ripple |
| Switch Kitty panes | Brief focus highlight |
| Move terminal cursor | Motion-blurred cursor trail |
| Ctrl+Shift+F12 | Reload Kitty configuration |

The Matrix ambience and spotlight are off by default. The ripple, focus highlight and cursor trail are event-driven.

### Smooth scrolling

- `pixel_scroll yes` enables sub-line scrollback movement for high-precision devices.
- `momentum_scroll 0.92` configures inertial finger scrolling on Wayland.
- `wheel_scroll_multiplier` controls mouse-wheel speed.
- `scroll_line_up smooth` and `scroll_line_down smooth` animate keyboard scrollback.

Momentum scrolling applies to touch/finger devices on Wayland; it does not turn a conventional mouse wheel into inertial scrolling.

### Notes

The pipeline uses shaders bundled with Kitty. It does not download shader code or depend on the Minmax Neovim theme. Shader animation increases GPU redraw activity while active; event-driven groups are idle when not triggered.
