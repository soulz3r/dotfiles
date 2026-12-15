# Platform support

| Platform | Package manager | Profiles | CI |
| --- | --- | --- | --- |
| Arch Linux | pacman + optional paru | Minimal, terminal, desktop (i3/Hyprland) | Linux validation |
| FreeBSD 15.x amd64 | pkg | Minimal, terminal, desktop (X11/i3) | FreeBSD 15.1 VM |
| Termux | pkg | Minimal, terminal | Mocked package-manager smoke tests |

## Profiles

- `minimal`: core packages and the smallest supported configuration set.
- `terminal`: core and development tools plus shell, editor, terminal, and CLI configuration.
- `desktop`: terminal profile plus platform desktop packages and desktop configuration.

Optional source builds and integrations are separate from the base profile: Deja, CLIAMP, Maple Mono fonts, and the managed FreeBSD yt-dlp virtual environment.

## Boundaries

- Windows detection exists only to produce an explicit unsupported-platform response.
- FreeBSD desktop support targets X11/i3, not a full Wayland desktop.
- Termux is a terminal profile, not a desktop environment.
- Arch desktop packages include both i3 and Hyprland groups in the desktop profile.
- CI verifies syntax, package-catalogue availability, mocked package behavior, linking safety, and selected configuration startup. It cannot prove hardware-specific runtime behavior.

See [FREEBSD.md](../FREEBSD.md) and [config/termux/README.md](../config/termux/README.md) for platform-specific setup details.
