# Shared CLI tools

Each CLI tool owns exactly one directory here. Native application configuration
lives in `<tool>/config/`; shell integration lives beside it as `shared.sh`,
`bash.sh`, `zsh.zsh`, and/or `fish.fish`. Tool-specific setup scripts and Fish
functions also stay with their owning tool.

The installer links this directory to `$XDG_CONFIG_HOME/dotfiles/tools`
(default: `~/.config/dotfiles/tools`). Bash login profiles load `.bashrc`;
Bash and Zsh load shared Bash/Zsh modules first, then their own adapters. Fish loads its
environment adapter in every session, then tool adapters and Fish-only
interactive workflows in interactive sessions.

Examples:
- `bat/config/themes` is linked to `~/.config/bat`; its theme, man pager,
  and `cat` wrapper are wired into the shells.
- `fastfetch/config` is selected per platform and linked to `~/.config/fastfetch`. Its shared shell adapter asks Fastfetch for plain module data, then `fastfetch/render.awk` centers the logo and information as one column without touching Fastfetch's terminal cursor output.
- `git/config` is linked to `~/.config/git`; its tracked config owns Git's MinMax Phosphor colors, while identity and credentials stay in the untracked `config.local`.
- `starship/starship.toml` is linked to `~/.config/starship.toml`; Bash, Zsh, and Fish load their native Starship adapters.
- `fzf/defaults` is the canonical palette; Bash, Zsh, Fish, the Hyprland
  launcher, and zplay all read it. Shell adapters initialize native key bindings.
- Cargo, Neovim, YAP, and package-manager adapters also live in their own
  directories. Package shortcuts adapt to FreeBSD/Termux `pkg`, Arch
  `pacman`, and Termux `apt`; Fish-only workflows remain Fish-specific.
- Git's Fish branch/commit picker is `git/fish-ui.fish`; the compatibility helper `git/setup.sh` is read-only because the tracked Git config owns its colors.
- LazyGit's native theme lives in `lazygit/config/config.yml` and is linked to `~/.config/lazygit/config.yml`.
- `btop/config` provides a MinMax Phosphor theme and a minimal first-run config; an existing `btop.conf` is preserved, and the theme file is linked independently.
- The Neovim adapter exposes `v` while leaving the system `vim` command alone.
- Docker's `dai` helper is available in Bash, Zsh, and Fish.
- `termux/` is inert outside Termux.

The same XDG config home is used by all shell loaders, tool adapters, and
installer links. Zsh plugin checkouts live under `$XDG_DATA_HOME/zsh/plugins`
so startup never dirties the linked dotfiles checkout. The shared environment
adapter selects an existing
`~/Projects` or `~/projects` directory for `PROJECTS_DIR`, preferring
`~/Projects`.
Shell directories contain only shell startup and shell-native behavior:
`config/bash`, `config/zsh`, and `config/fish`. They do not contain copies or
wrappers for individual CLI tools. Desktop applications and editor
configurations remain in their own application directories, such as
`config/tmux`, `config/kitty`, `config/vim`, and `config/nvim`. There are no
compatibility symlinks at the top level of `config/`; the canonical tool
configuration is always under `config/tools/<tool>`. Fish-only workflows such
as project navigation, process selection, and the action menu remain under
`config/fish/tools` because they are Fish shell functions, not standalone CLI tools.
