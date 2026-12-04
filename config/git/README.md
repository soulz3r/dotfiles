# Git

This directory owns Git's native XDG configuration.

The installer links this directory's tracked files into `~/.config/git`.
On first link, it moves an existing `~/.gitconfig` to the untracked
`~/.config/git/config.local`. The tracked config includes that local file,
so personal identity, email addresses, credential helpers, and machine-specific
settings stay out of the public dotfiles repository.

## Files

- `config`: portable Git defaults, aliases, colors, diff and merge behavior.
- `ignore`: global excludes for common OS and editor-generated files.
- `config.local`: generated locally by the installer; never commit it. The linker enables `delta` only when `delta --version` identifies the Git Delta pager, and removes stale Git-Delta pager entries when the executable is incompatible.

Git shell aliases and shell-specific integrations remain under
`config/tools/git/` for now. They are loaded by the shared shell adapter
system and are separate from Git's native configuration.
