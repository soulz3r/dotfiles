# Shared CLI tools

Each CLI tool owns one directory here. Native application configuration lives in
`<tool>/config/`; shell integration lives beside it as `shared.sh`,
`bash.sh`, `zsh.zsh`, and/or `fish.fish`.

The installer links this directory to `~/.config/dotfiles/tools`. Bash and Zsh
load shared POSIX-compatible modules first, then their own adapters. Fish loads
each tool's Fish adapter and then its Fish-only interactive workflows.

Examples:
- `bat/config/themes` is linked to `~/.config/bat`.
- `fastfetch/config` is selected per platform and linked to `~/.config/fastfetch`.
- `git/config` is linked to `~/.config/git`.
- `fzf/shared.sh` owns shared defaults; shell adapters initialize native key
  bindings without duplicating the palette.
- `termux/` is inert outside Termux.

Desktop applications and editor configurations remain in their own
application directories. Fish-only workflows such as project navigation,
process selection, and the action menu remain under `config/fish/tools`.
