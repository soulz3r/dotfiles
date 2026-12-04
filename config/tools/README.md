# Shared CLI tools

Each CLI tool owns one directory here. Native application configuration lives in
`<tool>/config/`; shell integration lives beside it as `shared.sh`,
`bash.sh`, `zsh.zsh`, and/or `fish.fish`.

The installer links this directory to `$XDG_CONFIG_HOME/dotfiles/tools`
(default: `~/.config/dotfiles/tools`). Bash login profiles load `.bashrc`;
Bash and Zsh load shared Bash/Zsh modules first, then their own adapters. Fish loads its
environment adapter in every session, then tool adapters and Fish-only
interactive workflows in interactive sessions.

Examples:
- `bat/config/themes` is linked to `~/.config/bat`; its theme, man pager,
  and `cat` wrapper are wired into the shells.
- `fastfetch/config` is selected per platform and linked to `~/.config/fastfetch`.
- `git/config` is linked to `~/.config/git`.
- `fzf/defaults` is the canonical palette; Bash, Zsh, Fish, the Hyprland
  launcher, and zplay all read it. Shell adapters initialize native key bindings.
- Cargo, Neovim, YAP, and package-manager adapters also live in their own
  directories. Package shortcuts adapt to FreeBSD/Termux `pkg`, Arch
  `pacman`, and Termux `apt`; Fish-only workflows remain Fish-specific.
- Git's Fish branch/commit picker is `git/fish-ui.fish`; the one-time color
  setup helper is `git/setup.sh`.
- The Neovim adapter exposes `v` while leaving the system `vim` command alone.
- Docker's `dai` helper is available in Bash, Zsh, and Fish.
- `termux/` is inert outside Termux.

The same XDG config home is used by all shell loaders, tool adapters, and
installer links. Zsh plugin checkouts live under `$XDG_DATA_HOME/zsh/plugins`
so startup never dirties the linked dotfiles checkout. The shared environment
adapter selects an existing
`~/Projects` or `~/projects` directory for `PROJECTS_DIR`, preferring
`~/Projects`.
Desktop applications and editor configurations remain in their own
application directories, such as `config/tmux`, `config/kitty`, `config/vim`,
and `config/nvim`. Compatibility links at the top level of `config/` point to
the canonical tool-owned config where older paths are still useful. Fish-only
workflows such as project navigation, process selection, and the action menu
remain under `config/fish/tools`.
