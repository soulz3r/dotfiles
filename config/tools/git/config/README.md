# Git

This directory contains Git's native XDG configuration and shared shell
integration. The installer links `config/tools/git/config` to
`~/.config/git`; Bash and Zsh load `shared.sh`, while Fish loads
`fish.fish`.

## Files

- `config`: global Git defaults, aliases, diff/merge behavior, and colors.
- `ignore`: global excludes for common OS and editor-generated files.

The configuration intentionally does not set `user.name` or `user.email`;
those personal identity values remain local to the user. It avoids optional
pager dependencies so Git works immediately after linking.
