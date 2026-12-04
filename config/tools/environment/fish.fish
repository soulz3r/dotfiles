# Shared Fish environment.
if not set -q XDG_CONFIG_HOME; or not string match -rq '^/' -- "$XDG_CONFIG_HOME"
    set -gx XDG_CONFIG_HOME "$HOME/.config"
end
if not set -q XDG_CACHE_HOME; or not string match -rq '^/' -- "$XDG_CACHE_HOME"
    set -gx XDG_CACHE_HOME "$HOME/.cache"
end
if not set -q XDG_DATA_HOME; or not string match -rq '^/' -- "$XDG_DATA_HOME"
    set -gx XDG_DATA_HOME "$HOME/.local/share"
end
if not set -q XDG_STATE_HOME; or not string match -rq '^/' -- "$XDG_STATE_HOME"
    set -gx XDG_STATE_HOME "$HOME/.local/state"
end
set -q EDITOR; or set -gx EDITOR "nvim --wait"
set -q VISUAL; or set -gx VISUAL "$EDITOR"
set -q PAGER; or set -gx PAGER less
set -q MANPAGER; or set -gx MANPAGER 'less -R'
if command -q bat
    set -gx MANPAGER "sh -c 'col -bx | bat --language man --style=plain'"
    set -gx MANROFFOPT -c
else if command -q batcat
    set -gx MANPAGER "sh -c 'col -bx | batcat --language man --style=plain'"
    set -gx MANROFFOPT -c
end
set -gx GROFF_NO_SGR 1
set -gx BAT_THEME "Minmax Phosphor"
if not set -q PROJECTS_DIR; or test -z "$PROJECTS_DIR"
    if test -d "$HOME/Projects"
        set -gx PROJECTS_DIR "$HOME/Projects"
    else if test -d "$HOME/projects"
        set -gx PROJECTS_DIR "$HOME/projects"
    else
        set -gx PROJECTS_DIR "$HOME/Projects"
    end
end
fish_add_path --global --prepend "$HOME/.local/bin"

if test (uname -s) = FreeBSD; and test -d /usr/local/llvm19/bin
    fish_add_path --global --prepend /usr/local/llvm19/bin
end

if set -q TERMUX_VERSION
    set -gx NVIM_APPNAME nvim-termux
end
