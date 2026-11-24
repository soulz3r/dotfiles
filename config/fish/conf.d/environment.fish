# Editor defaults.
set -q EDITOR; or set -gx EDITOR nvim
set -q VISUAL; or set -gx VISUAL "$EDITOR"
set -q PAGER; or set -gx PAGER less
set -q MANPAGER; or set -gx MANPAGER 'less -R'

# Keep the project root predictable while allowing an explicit user override.
set -q PROJECTS_DIR; or set -gx PROJECTS_DIR "$HOME/projects"

# Keep user-local executables available without duplicating PATH entries.
fish_add_path --global --prepend "$HOME/.local/bin"
