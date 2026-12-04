# Shared Fish environment.
set -q EDITOR; or set -gx EDITOR nvim
set -q VISUAL; or set -gx VISUAL "$EDITOR"
set -q PAGER; or set -gx PAGER less
set -q MANPAGER; or set -gx MANPAGER 'less -R'
set -gx GROFF_NO_SGR 1
set -gx BAT_THEME "Minmax Phosphor"
set -q PROJECTS_DIR; or set -gx PROJECTS_DIR "$HOME/projects"
fish_add_path --global --prepend "$HOME/.local/bin"

if test (uname -s) = FreeBSD; and test -d /usr/local/llvm19/bin
    fish_add_path --global --prepend /usr/local/llvm19/bin
end

if set -q TERMUX_VERSION
    set -gx NVIM_APPNAME nvim-termux
end
