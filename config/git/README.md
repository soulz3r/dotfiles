# Git

This directory is the XDG Git configuration and is linked to `~/.config/git` by the dotfiles installer on Arch and Termux.

## Files

- `config`: global Git defaults, aliases, diff/merge behavior, and color configuration.
- `ignore`: global excludes for common OS and editor-generated files.

Git reads `~/.config/git/config` automatically when using the default XDG config location. No setup script or Fish startup hook is required.

The configuration intentionally does not set `user.name` or `user.email`; those are personal identity values and should remain local to the user. It also does not require optional tools such as Delta. The configuration avoids optional pager dependencies so Git works immediately after linking.