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

On Arch Linux, linking configuration also installs and enables a small system
service that disables the GPP0 ACPI wake source at boot. This works around
immediate wakeups on systems affected by that firmware issue. The installer
uses `sudo` to place the system service; the service checks the current state
before changing it, so it will not accidentally re-enable GPP0.

The installer detects Arch Linux or Termux. Windows package entries are
currently dormant; Windows installation is not implemented.

On Termux, the installer links the Hackerman color palette and runs
`termux-reload-settings` when available. Optional display settings are in
`config/termux/termux.properties.example`. Merge them manually into
`~/.termux/termux.properties`; do not replace that file because it may
contain your keyboard and extra-key layout.



## Codex CLI

Codex configuration is shared between Arch and Termux through
`config/codex/`. The linker installs the portable `config.toml`,
global `AGENTS.md`, command rules, and reusable skills. It links only
managed files into `CODEX_HOME` (default `~/.codex`) and user skills into
`~/.agents/skills`; it never replaces the Codex home or skills directories.

Authentication, provider credentials, sessions, history, logs, caches,
databases, and device-specific overrides remain local and are excluded from
version control. The Codex CLI itself is installed separately. See
`config/codex/README.md` for the managed files and privacy boundary.

## Herdr Vim-first workflow

Herdr uses a Vim-first keymap. The configured prefix is `Ctrl+Space`, which
acts as its leader key. Press `prefix+w` to enter Navigate mode, then move
between panes with `h/j/k/l`. Press `prefix+[` for Vim-style scrollback copy
mode: use `h/j/k/l`, `w/b/e`, `v` or `V` to select, `y` to yank, and
`/` then `n/N` to search. The pane keeps running while copy mode is active.

Herdr's prefix mappings follow the useful parts of the Neovim keymap:

| Neovim action | Herdr action |
| --- | --- |
| `<C-h/j/k/l>` window movement | `prefix+w`, then `h/j/k/l` |
| `<leader>sv` / `<leader>sh` | `prefix+v` / `prefix+minus` |
| `<leader>sx` close split | `prefix+x` |
| `<leader>tn` / `<leader>tp` | `prefix+n` / `prefix+p` |
| `<leader>td` close tab | `prefix+shift+x` |
| Vim visual yank | `prefix+[`, select with `v`/`V`, then `y` |

Herdr cannot inherit Neovim plugins, LSP, completion, buffer commands, or editor
options. Those remain Neovim's responsibility; this keymap ports the navigation
and selection habits that make sense for a multiplexer.

On Arch, `./install i` installs the File Editor & Viewer (FEV) through
Herdr's plugin manager after Herdr is available. FEV requires Herdr 0.9.0 or
newer; older versions are left unchanged and the plugin installation is
skipped with a warning. Herdr's interactive installer preview lets you review
the plugin source and build command before confirming.

Press `prefix+m` to open FEV in a split pane. It can browse the focused pane's
directory, render Markdown with Mermaid, Graphviz and LaTeX, display images
through Kitty graphics, and preview source/config files. FEV is a document
viewer, not a live renderer for Codex's terminal responses.


## BoxTube YouTube TUI

Arch installation includes [BoxTube](https://github.com/razeenwasif/boxtube-tui), a
keyboard-driven YouTube client with inline thumbnails and in-terminal playback
through mpv.

Run `./install i` to install it. The installer keeps the upstream checkout and
a dedicated Python virtual environment under
`${XDG_DATA_HOME:-~/.local/share}/boxtube`, then creates a `boxtube` command in `~/.local/bin` when that name is free.
Existing files or links are left untouched. Python dependencies, including yt-dlp, stay
isolated from system Python. Python 3.10+ and mpv are required; both are
included in the Arch package list.

The dotfiles setup applies an Everforest dark theme, enables Kitty graphics for video, and copies initial app settings into `${XDG_CONFIG_HOME:-$HOME/.config}/boxtube/config.toml` without replacing an existing config. The in-app Settings screen can change those values later.

The installer also upgrades the virtual environment's yt-dlp with its `default` extra, which includes the matching EJS JavaScript challenge solver. A JavaScript runtime alone is not sufficient for current YouTube playback; the solver scripts must be installed too. The Arch package set includes Node.js, while Deno is also supported and preferred when available.

Personalized tabs use the Netscape-format cookie file at `${XDG_CONFIG_HOME:-$HOME/.config}/boxtube/cookies.txt`. These cookies are separate from playback: keep `playback_cookies = false` for normal videos. Sending account cookies to mpv can force a less reliable authenticated extraction path. See [BoxTube setup and troubleshooting](config/boxtube/README.md) for Zen export, updates, and playback checks.

Press **Super+Y** to open BoxTube in a true fullscreen floating Kitty popup on the focused monitor. Press it again to hide the window without stopping the app; press it once more to restore the same fullscreen session.

You can also launch it directly from Kitty with:

```sh
~/.local/share/boxtube/.venv/bin/boxtube
```

If `~/.local/bin/boxtube` already belongs to another installation, the installer leaves it untouched. The Super+Y launcher uses the dedicated virtual environment directly.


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


## Termux

See [Termux setup and compatibility](config/termux/README.md) for the Android terminal setup and supported subset.
