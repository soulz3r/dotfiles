# Bash configuration

Bash has fixed startup-file names, so the installer keeps small launchers in
`~/.bashrc` and the active login profile. The actual configuration is stored
here under `$XDG_CONFIG_HOME/bash`.

- `bashrc`: interactive loader
- `environment`: user environment overrides
- `aliases`: user aliases
- `functions/*.bash`: user functions
- `local`: optional machine-local settings; this file is not managed or
  overwritten by the installer

Shared application defaults and per-app Bash integrations are loaded from
`$XDG_CONFIG_HOME/dotfiles/tools`.
