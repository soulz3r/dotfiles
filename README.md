# dotfiles

A modular, platform-aware shell and terminal configuration. Each CLI tool owns
its configuration under `config/tools/<tool>`; shell directories contain only
shell startup and shell-native behavior.

## Supported platforms

| Platform | Support | Profile |
| --- | --- | --- |
| Arch Linux | Full | Desktop and terminal setup, including Hyprland, Waybar, Kitty, and AUR tools |
| FreeBSD 15.x amd64 | Supported terminal and X11/i3 desktop profile | Bash, Zsh, Fish, Vim, Neovim, Kitty, i3, tmux, CLI tools, and X11 clipboard integration |
| Termux (Android) | Supported terminal profile | Zsh by default, Bash, Fish, Neovim, tmux, Android integrations, and CLI tools |
| Windows | Not implemented | Package installation and configuration linking are not supported |

See [PLATFORMS.md](PLATFORMS.md) for the feature matrix, platform limitations,
clipboard behavior, and what CI can actually verify. Platform-specific setup
notes live in [FREEBSD.md](FREEBSD.md) and [config/termux/README.md](config/termux/README.md).

## Install

Install Git and Bash using the platform's package manager, then clone the
repository and run the installer:

```sh
git clone --branch beta https://github.com/soulz3r/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
./install
```

When launched in a terminal, `./install` opens the centered MinMax
installer menu. Select **Install everything** to run the complete setup, or
choose an individual operation. In non-interactive sessions, `./install`
keeps its automatic full-install behavior. The dashboard reports stage status,
recent activity, and useful failure output. When it finishes, it restores the
terminal and prints a final report plus recent output, so the result remains
visible in scrollback. Full run logs are kept under
`$XDG_STATE_HOME/dotfiles/logs` (default: `~/.local/state/dotfiles/logs`).
Set `NO_COLOR=1` or redirect output to use its plain-text renderer.

The full install configures the platform package set, links supported
configurations, and synchronizes and verifies Neovim plugins on supported
platforms. Source-built extras are deliberately separate: Deja is installed
with `./install --deja`, and the patched FreeBSD CLIAMP build is installed
with `./install --cliamp`. They do not hold the base dotfiles setup hostage.

Use the explicit stages when needed:

- `./install i` installs packages only.
- `./install l` links configurations only.
- `./install --repair` repairs links and synchronizes Neovim plugins.
- `./install --check` runs read-only environment diagnostics.
- `./install --dry-run` previews the default plan without changing anything.
- `./install --deja` builds the pinned Deja release as an optional extra.
- `./install --cliamp` builds the patched CLIAMP release on FreeBSD.

The installer detects Arch Linux, FreeBSD, and Termux. It refuses unsupported
platforms instead of pretending that their setup succeeded. Existing
unmanaged configuration paths are preserved or require confirmation before
replacement.

## Repository layout

- `config/tools/<tool>`: canonical CLI tool configuration and shell adapters.
- `config/bash`, `config/zsh`, `config/fish`: shell startup and shell-native behavior.
- `config/nvim`, `config/vim`, `config/tmux`, and other application directories:
  native application configuration.
- `packages/<platform>/`: declarative package manifests, split by purpose.
- `installers/`: shared, Arch, and FreeBSD installation operations.
- `utils/`: compatibility loaders, platform detection, linking, and the optional UI.
- `docs/ARCHITECTURE.md` and `docs/PLATFORMS.md`: module boundaries and support claims.
- `tests/`: syntax, manifest, linking, and platform-behavior checks.
