# dotfiles

Personal dotfiles for two actively supported environments: **Arch Linux** and
**Termux on Android**. Shared tools keep a consistent workflow; desktop-only
configuration stays out of the Android install.

## Platforms

### Arch Linux + Hyprland

The Arch install includes the shared Bash, Fish, Git, and Neovim configuration,
plus desktop-specific Hyprland, Kitty, launcher, Herdr, CLIamp, and fontconfig
settings. The launcher is a Kitty-based desktop application and file launcher;
its Hyprland popup integration is not part of the Termux setup.

Herdr's native `herdr-reader` mod provides Markdown and image previews, Markdown editing, and Mermaid diagram rendering. The Arch installer fetches a pinned upstream revision and installs it when `herdr-app` is available. It requires Node.js 22+ and npm. The optional Files-pane integration is intentionally left out of the automatic install because it changes the active Herdr layout; run the upstream installer with `--files` if you want that integration.

### Termux on Android

Termux receives:

- Bash and Fish shell configuration with the shared Oh My Posh prompt.
- Git global configuration and ignore rules.
- Neovim configuration.
- Fastfetch with a Chafa-rendered logo for terminal compatibility.
- Hackerman terminal colors in `~/.termux/colors.properties`.
- FZF, ripgrep, fd, bat, lazygit, Chafa, and the shared shell workflows.
- Termux:API command-line tools and Fish Android API helpers; Bash includes Termux shell and package shortcuts.

The Termux:API Android companion app must also be installed from the same
distribution source as Termux. Installing the package does not grant Android
permissions or invoke device APIs during shell startup.

## Install

From the repository root:

```sh
./install i  # install platform packages
./install l  # link platform-appropriate configuration
```

The installer detects Arch Linux or Termux. Windows package entries are
currently dormant; Windows installation is not implemented.

On Termux, the installer links the Hackerman color palette and runs
`termux-reload-settings` when available. Optional display settings are in
`config/termux/termux.properties.example`. Merge them manually into
`~/.termux/termux.properties`; do not replace that file because it may
contain your keyboard and extra-key layout.

## Theme

**Hackerman** is the canonical terminal palette, defined in
`config/theme/hackerman/colors.toml`. Kitty and Termux use the same ANSI
colors; the Termux palette is kept in sync with the canonical TOML source.

FZF deliberately uses the separate **Minmax phosphor** interface palette:
green hierarchy, amber matches, and transparent terminal backgrounds. Bash
and Fish share the same FZF colors on both platforms.


## Structure

- `config/`: application and shell configurations.
- `config/termux/`: Termux colors and safe-to-merge display settings.
- `config/theme/`: canonical terminal palettes.
- `utils/`: platform detection, package lists, and symlink installation.
- `tests/`: cross-platform configuration and shell syntax checks.

Run repository checks with:

```sh
bash tests/check.sh
bash config/launcher/tests/run.sh
```
