# Platform support

| Platform | Package manager | Configuration profile | CI |
| --- | --- | --- | --- |
| Arch Linux | pacman + paru | Shell, CLI, i3, Hyprland, Waybar, Kitty, Neovim | Linux validation |
| FreeBSD 15.x amd64 | pkg | Shell, CLI, X11/i3, Kitty, Neovim, CLIAMP support | FreeBSD 15.1 VM |
| Termux | pkg | Shell, CLI, Neovim Termux profile, tmux, Android integration | Mocked package-manager smoke tests |

## Package manifests

Package names are plain text under `packages/<platform>/`, separated by purpose.
The current Arch default installs both desktop package groups. This is intentional
compatibility with the existing default install; profile selection can be added
without rewriting package installation logic.

## Boundaries

- The installer does not support Windows yet. Detection is present only to give
  an explicit unsupported-platform response.
- FreeBSD desktop support targets X11/i3, not a full Wayland desktop.
- Termux is a terminal profile, not a desktop environment.
- CI verifies syntax, package-catalogue availability, mocked package behavior,
  linking safety, and selected configuration startup. It cannot prove every
  hardware-specific runtime behavior.

See [FREEBSD.md](../FREEBSD.md) and [config/termux/README.md](../config/termux/README.md)
for platform-specific setup details.
