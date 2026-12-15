# i3

MinMax Phosphor i3 configuration for Arch Linux and FreeBSD.

## Keybindings

| Keys | Action |
| --- | --- |
| Super + Enter | Open Kitty |
| Super + D | Application launcher |
| Super + Shift + D | Command launcher |
| Super + Shift + W | Window switcher |
| Super + H/J/K/L | Focus direction |
| Super + Shift + H/J/K/L | Move window |
| Super + R | Enter resize mode |
| H/J/K/L or arrows | Resize in resize mode |
| Escape / Enter | Leave resize mode |
| Super + 1..0 | Switch workspace 1..10 |
| Super + Shift + 1..0 | Move window to workspace |
| Super + Tab | Previous workspace |
| Super + Shift + Space | Toggle floating |
| Super + Space | Toggle tiling/floating focus |
| Super + Minus | Show scratchpad |
| Super + Shift + Minus | Send window to scratchpad |
| Super + F | Fullscreen |
| Super + B / V | Horizontal / vertical split |
| Super + S / W / E | Stacking / tabbed / split layout |
| Super + Shift + V | Clipboard history (CopyQ) |
| Print | Region screenshot |
| Super + Print | Fullscreen screenshot |
| Super + Shift + X | Lock screen |
| Super + Shift + C | Reload configuration |
| Super + Ctrl + R | Restart i3 |
| Super + Shift + E | Exit prompt |

Optional integrations (Picom, Dunst, Flameshot, playerctl, brightnessctl,
NetworkManager applet, and dex) are started or called only when installed.
The display helper prefers HDMI-A-0 at 1366x768/75 Hz when that mode exists,
otherwise it uses the primary output's preferred mode. TearFree is attempted
only when the driver exposes the property.

## Dependencies

Required for the core workflow: i3, i3status, Kitty, and Rofi.
Recommended extras: i3lock, xss-lock, Picom, Dunst, Flameshot, CopyQ, dex,
playerctl, brightnessctl, and feh.
