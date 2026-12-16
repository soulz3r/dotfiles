# MinMax Phosphor i3 desktop

A modular X11 desktop for Arch Linux and FreeBSD. i3 is the window manager;
Picom provides compositing, while Rofi, Dunst, and small scripts provide the
desktop shell.

## Features

- MinMax Phosphor window colors with graphite surfaces, subdued #30384F borders, #2A2F44 inactive borders, muted #536B5B focused borders, and readable #C6CAD8 foregrounds; four named workspaces (MAIN, WEB, MUSIC, SOCIAL); a native i3bar statusline with MinMax workspace states, graphite surfaces, and Maple Mono NF typography; 8px inner gaps and 3px outer gaps.
- A native i3bar status generator showing RAM used/total in GiB plus its percentage and a compact clock; memory usage is read from FreeBSD VM page counters without extra monitoring daemons.
- Four named workspaces, Vim-style navigation, resize mode, scratchpad, floating
  windows, automatic Firefox placement on WEB, manual MUSIC and SOCIAL workspaces, and dialog rules.
- Picom balanced, performance, and XRender compatibility profiles.
- Upstream Picom open/close/show/hide animations. Geometry animations are
  intentionally disabled because upstream documents them as experimental.
- Selective launcher blur, rounded corners, soft shadows, and VSync.
- Rofi application, command, and window launchers using an adapted adi1090x type-1/style-3 layout, recolored with the canonical MinMax Phosphor palette; dedicated volume and session menus; a standalone Super tap opens the app launcher and closes any Rofi menu.
- A persistent Xmodmap entry reserves keycode 248 for F13; the i3 session loads it before starting xcape, allowing a lone Super tap to trigger the launcher without interfering with Super key combinations.
- Dunst notification styling and xsettingsd GTK/font/cursor settings.
- CopyQ clipboard history, Flameshot screenshots, feh wallpaper restore/random.
- Native audio volume keys: pactl on Linux and mixer(8) on FreeBSD.
- xss-lock/i3lock idle locking, DPMS timeouts, and optional PolicyKit agent.
- Display helper prefers the primary connected monitor's preferred mode; explicit mode/rate overrides are available through `MINMAX_DISPLAY_MODE` and `MINMAX_DISPLAY_RATE`.

On Xorg-only installations, run `startx` from a local console; the managed `~/.xinitrc` starts i3. Display managers can launch their i3 session directly.

## Keybindings

| Keys | Action |
| --- | --- |
| Super + Enter | Kitty |
| Tap Super by itself | Application launcher; tap again to close any Rofi menu |
| Super + Shift + D | Command launcher (tap Super to close) |
| Super + Tab | Window switcher (tap Super to close) |
| Super + H/J/K/L | Focus |
| Super + Shift + H/J/K/L | Move window |
| Super + R | Resize mode |
| H/J/K/L or arrows | Resize in resize mode |
| Escape / Enter | Leave resize mode |
| Super + 1..4 | Switch MAIN / WEB / MUSIC / SOCIAL |
| Super + Shift + 1..4 | Move window to MAIN / WEB / MUSIC / SOCIAL |
| Super + Ctrl + Left/Right | Previous/next workspace |
| Super + Ctrl + Tab | Previous workspace |
| Super + Space | Toggle focus between tiling/floating |
| Super + Shift + Space | Toggle floating |
| Super + Minus | Show scratchpad |
| Super + Shift + Minus | Send window to scratchpad |
| Super + F | Fullscreen |
| Super + B / V | Horizontal / vertical split |
| Super + S / W / E | Stacking / tabbed / split layout |
| Super + Shift + P | Session menu (lock, suspend, logout, reboot, power off; tap Super to close) |
| Super + Shift + M | Volume menu (volume, output mute, microphone mute, graphical mixer; tap Super to close) |
| Super + Shift + X | Lock screen |
| Super + Shift + O | Random wallpaper |
| Super + Shift + V | CopyQ clipboard history |
| Super + Shift + N | Dunst notification history |
| Print / Super + Print | Region / fullscreen screenshot |
| Super + F12 | Toggle balanced/performance compositor |
| Super + Shift + F12 | Performance compositor profile |
| Super + Ctrl + F12 | XRender compatibility profile |
| Super + Shift + C | Reload i3 configuration |
| Super + Ctrl + R | Restart i3 |

## Picom profiles

The selected profile is stored under XDG_STATE_HOME/i3/picom-profile
(default: ~/.local/state/i3/picom-profile).

- balanced: GLX, VSync, damage tracking, subtle shadows, selective Rofi blur,
  and short window open/close animations.
- performance: GLX, VSync, and damage tracking with decorative effects off.
- compat: XRender fallback with conservative shadows and fades.

Use the manager directly:

    ~/.config/i3/scripts/compositor status
    ~/.config/i3/scripts/compositor set balanced
    ~/.config/i3/scripts/compositor set performance
    ~/.config/i3/scripts/compositor set compat
    ~/.config/i3/scripts/compositor stop

Picom's GLX backend requires working OpenGL support. If it causes artifacts or
fails to start, select compat. Blur is limited to Rofi. Upstream Picom can
animate window lifecycle events; i3 workspace transitions themselves are not
animated by Picom.

## Wallpaper

Place images in ~/Pictures/Wallpapers, then use Super + Shift + O or:

    ~/.config/i3/scripts/wallpaper random
    ~/.config/i3/scripts/wallpaper set /path/to/image.jpg

The bundled `assets/soulz3r-wallpaper.png` is applied with feh whenever the i3 session starts. The selected image is saved under `${XDG_STATE_HOME:-~/.local/state}/i3/wallpaper`; the random wallpaper command can still replace it for the current session.

## Optional integrations

The desktop still starts if optional applications are missing. NetworkManager's
applet is started only when present; FreeBSD's OSS mixer is supported directly.
