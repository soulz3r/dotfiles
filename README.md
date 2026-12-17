# dotfiles

A modular, platform-aware shell and terminal configuration. Each CLI tool owns
its configuration under `config/tools/<tool>`; shell directories contain only
shell startup and shell-native behavior.

## Supported platforms

| Platform | Support | Profiles |
| --- | --- | --- |
| Arch Linux | Supported | Minimal, terminal, desktop (i3 / Hyprland) |
| FreeBSD 15.x amd64 | Supported | Minimal, terminal, X11/i3 desktop |
| Termux (Android) | Supported | Minimal, terminal |
| Windows | Not implemented | Detection only |

See [PLATFORMS.md](PLATFORMS.md) and [FREEBSD.md](FREEBSD.md) for support boundaries.

## Install

Install Git and Bash using the platform package manager, clone the repository,
then run the installer:

```sh
git clone --branch beta https://github.com/soulz3r/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
./install
```

The numbered menu is optional. The command line is the primary interface. On Arch, desktop defaults to Hyprland; use `--compositor i3` to select the X11/i3 package and configuration set:

```sh
./install full --yes
./install packages --yes
./install link --yes
./install repair --yes
./install status
./install full --dry-run
./install full --compositor i3 --dry-run
```

## Quick start by platform

- **Arch Linux:** `./install full --yes` defaults to Hyprland. Use
  `./install full --compositor i3 --yes` for the X11/i3 package and config set.
- **FreeBSD 15.x:** `./install full --yes` uses the supported X11/i3 desktop.
- **Termux:** `./install full --yes` selects the terminal profile automatically.

See [PLATFORMS.md](PLATFORMS.md) for package-manager behavior, feature boundaries,
and validation details.

A non-interactive mutating run requires `--yes`. Every mutating command prints
its plan first. Existing unmanaged files are preserved by default; use
`--force` to replace with a backup or `--ask` for one interactive confirmation covering all unmanaged destinations encountered during linking.

Options include `--profile minimal|terminal|desktop`, `--compositor i3|hyprland` (Arch desktop only), `--verbose`,
`--quiet`, `--force`, `--ask`, and `--dry-run`. Arch desktop defaults to Hyprland; choose `--compositor i3` to install and link only the i3 desktop set. Optional integrations have dedicated commands: `deja`, `cliamp`, `fonts`, `yt-dlp`, and the Arch-only `gpp0-wakeup` workaround. Their flag forms (`--deja`, `--cliamp`, `--fonts`, `--yt-dlp`, and `--gpp0-wakeup`) remain available to add stages to a full install. Use `./install help` for the complete command and safety reference.

Stage output is captured rather than streamed by default. Use `--verbose` to
display it. Every run writes a log under
`$XDG_STATE_HOME/dotfiles/logs/` (default:
`~/.local/state/dotfiles/logs/`). The final summary remains in normal terminal
scrollback after the command exits.

## Repository layout

- `config/`: native application configuration and shared shell integrations.
- `packages/<platform>/`: declarative package manifests split by purpose.
- `installers/`: shared and platform-specific installation operations.
- `linkers/`: shell, editor, desktop, and tool linking operations.
- `ui/`: line-oriented presentation modules; installer logic does not depend on terminal control.
- `lib/installer/`: command parsing, orchestration, stages, diagnostics, and reporting.
- `tests/`: syntax, manifest, linking, and platform-behavior checks.
- `docs/`: architecture and supported-platform boundaries.

## Local identity and authentication

The tracked Git configuration contains portable defaults only. The installer
keeps personal and machine-specific Git settings in
`$XDG_CONFIG_HOME/git/config.local` (normally `~/.config/git/config.local`).
An existing `~/.gitconfig` is migrated there when no local file already
exists. The private `config.local` includes the portable XDG defaults, keeping
personal identity and credentials separate from tracked settings. If an
independent `~/.gitconfig` and `config.local` both exist, both are preserved
without overwriting either; the existing home file remains Git's active global
config until the user chooses to merge them.

Set your identity locally after installation:

```sh
git config --file ~/.config/git/config.local user.name "Your Name"
git config --file ~/.config/git/config.local user.email "you@example.com"
```

Credential helpers, signing keys, SSH paths, and other host-specific Git
settings belong in that same local file, not in the repository.

Zsh plugin repositories are kept under `$XDG_DATA_HOME/zsh/plugins`. Shell
startup only loads plugins already installed there. Run `zplugin-install`
inside Zsh to install missing fallback plugins, and `zplugin-update` when you
want to update those checkouts explicitly.

GitHub CLI authentication is independent of Git configuration. Authenticate
each machine with `gh auth login`; keep its authentication state in the
GitHub CLI's user configuration and never copy it into this repository.
Machine-specific Codex project trust and hook state are also excluded from the
shared Codex configuration.
