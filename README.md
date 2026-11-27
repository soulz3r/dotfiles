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


## Herdr Markdown viewer

On Arch, `./install i` installs the File Editor & Viewer (FEV) through
Herdr's plugin manager after Herdr is available. FEV requires Herdr 0.9.0 or
newer; older versions are left unchanged and the plugin installation is
skipped with a warning. Herdr's interactive installer preview lets you review
the plugin source and build command before confirming.

Inside Herdr, press `prefix+m` to open FEV in a split pane. It can browse the
focused pane's directory, render Markdown with Mermaid, Graphviz and LaTeX,
display images through Kitty graphics, and preview source/config files. FEV
is a document viewer, not a live renderer for Codex's terminal responses.

The plugin is installed and updated by Herdr itself; the dotfiles repository
only manages the keybinding. To update it manually, run
`herdr plugin update file-editor-viewer`.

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
