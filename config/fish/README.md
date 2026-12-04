# Fish

Fish keeps its shell-native startup and interactive workflows. Shared CLI tool
configuration lives exclusively in `config/tools/<tool>` and is linked to
`$XDG_CONFIG_HOME/dotfiles/tools` (default: `~/.config/dotfiles/tools`).

## Structure

- `config.fish`: quiet entry point.
- `conf.d/`: Fish startup configuration, loaded automatically.
- `tools/`: Fish-only workflows such as navigation, project search, process
  selection, the action menu, and the cheatsheet.
- Git branch and commit pickers are owned by `config/tools/git/fish-ui.fish`.
- `../tools/<tool>/fish.fish`: each shared CLI tool's Fish adapter.
- `../tools/<tool>/config/`: native application configuration, linked to the
  application's XDG directory by the installer.

Fish loads the shared environment adapter in every session, then loads tool
adapters and Fish-only workflows in interactive sessions. Bash login profiles
forward to `.bashrc`; Bash and Zsh use the same tool directories through
`shared.sh` and their respective shell adapters. This keeps fzf colors, tool defaults, Git helpers, and prompt configuration
in one place rather than maintaining three unrelated copies.

## Everyday workflow

- Oh My Posh uses the Minmax Phosphor theme.
- Fish keeps its standard Emacs-style key bindings.
- Native fzf Fish integration provides history, file, and directory search.
- zoxide backs `cd`, with `z` and interactive `zi`.
- `PROJECTS_DIR` prefers an existing `~/Projects`, falls back to `~/projects`,
  and can be overridden in the environment.
- Fuzzy navigation: `fcd`, `cproj`, `fopen`, `tfiles`, `frg`, `fkill`,
  `mkcd`, and `croot`.
- `fmenu` opens the interactive shell action palette.
- `fish_cheatsheet` searches abbreviations, functions, keybindings, settings,
  and optional dependencies.
- Tool-aware abbreviations cover lsd/eza, bat, fd, ripgrep, fzf, Git, Neovim,
  Cargo, YAP, and Termux package management.

Interactive workflows remain defined when optional dependencies are missing
and report the missing dependency when invoked.

## Termux integration

The shared Termux adapter lives at `config/tools/termux/fish.fish`. It exposes
optional Android clipboard, sharing, notification, battery, Wi-Fi, haptics,
wake-lock, media, volume, brightness, flashlight, download, and storage helpers.
Each function is defined only when its corresponding Termux:API command exists.

The installer includes `termux-api`, but the Android companion app must also be
installed from the same distribution source as Termux. Android actions are
explicit except the best-effort notification after long foreground commands.

## Install and checks

Run `./install l` from the repository root. The installer links the central
tool adapters and shell configuration. Fish automatically loads
`conf.d/*.fish`, which sources shared tool adapters and then Fish-only
workflows.

Run `bash tests/check.sh` and `bash config/launcher/tests/run.sh` to validate
the repository.
