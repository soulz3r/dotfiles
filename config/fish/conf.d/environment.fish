# Editor defaults.
set -q EDITOR; or set -gx EDITOR nvim
set -q VISUAL; or set -gx VISUAL "$EDITOR"
set -q PAGER; or set -gx PAGER less
set -q MANPAGER; or set -gx MANPAGER 'less -R'

# Minmax Phosphor syntax highlighting for bat.
set -gx BAT_THEME "Minmax Phosphor"

# Make groff use overstrikes so LESS_TERMCAP_* can color man-page formatting.
set -gx GROFF_NO_SGR 1

# Keep the project root predictable while allowing an explicit user override.
set -q PROJECTS_DIR; or set -gx PROJECTS_DIR "$HOME/projects"

# Keep user-local executables available without duplicating PATH entries.
fish_add_path --global --prepend "$HOME/.local/bin"

# Select the lightweight Neovim profile on Termux.
if set -q TERMUX_VERSION
	set -gx NVIM_APPNAME nvim-termux
end
