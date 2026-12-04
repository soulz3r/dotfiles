# User environment settings for Zsh.
# /usr/local/etc/zshenv sets ZDOTDIR before this file is loaded.

# XDG Base Directory defaults.
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"

# Zsh-specific runtime directories.
export ZSH_CACHE_DIR="$XDG_CACHE_HOME/zsh"
export ZSH_STATE_DIR="$XDG_STATE_HOME/zsh"

# Keep PATH unique when nested shells are started.
typeset -U path PATH
path=("$HOME/.local/bin" $path)

# Shared editor defaults.
export EDITOR="nvim --wait"
export VISUAL="nvim --wait"

# Use bat for man pages when available; otherwise retain the shared less setup.
if command -v bat >/dev/null 2>&1; then
    export MANPAGER="sh -c 'col -bx | bat --language man --style=plain'"
    export MANROFFOPT="-c"
elif command -v batcat >/dev/null 2>&1; then
    export MANPAGER="sh -c 'col -bx | batcat --language man --style=plain'"
    export MANROFFOPT="-c"
fi
