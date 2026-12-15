# Git

This directory owns Git's native XDG configuration.

The installer links this directory's tracked files into `~/.config/git`.
On first link, it moves an existing `~/.gitconfig` to the untracked
`~/.config/git/config.local` when no local file already exists. If both files
already exist, the installer preserves both. Git reads the XDG global config
first and then `~/.gitconfig`, so the legacy home file retains precedence.
The tracked config includes `config.local`; personal identity, email addresses,
credential helpers, and machine-specific settings stay out of this repository.

## Files

- `config`: portable Git defaults, MinMax Phosphor colors, aliases, diff and merge behavior.
- `ignore`: global excludes for common OS and editor-generated files.
- `config.local`: generated locally by the installer; never commit it. The linker enables
  `delta` only when `delta --version` identifies the Git Delta pager, and removes stale
  Git-Delta pager entries when the executable is incompatible.

Git shell aliases and shell-specific integrations remain under
`config/tools/git/`. They are loaded by the shared shell adapter system and
are separate from Git's native configuration. Git colors are owned by the
tracked XDG config; the legacy setup helper is now read-only.
