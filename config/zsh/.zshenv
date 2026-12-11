# User environment settings for Zsh.
# The platform system zshenv selects this XDG directory before this file loads.

# XDG Base Directory defaults. Relative values are invalid and fall back.
[[ "${XDG_CONFIG_HOME:-}" == /* ]] || export XDG_CONFIG_HOME="$HOME/.config"
[[ "${XDG_CACHE_HOME:-}" == /* ]] || export XDG_CACHE_HOME="$HOME/.cache"
[[ "${XDG_DATA_HOME:-}" == /* ]] || export XDG_DATA_HOME="$HOME/.local/share"
[[ "${XDG_STATE_HOME:-}" == /* ]] || export XDG_STATE_HOME="$HOME/.local/state"

# Zsh-specific runtime directories.
export ZSH_CACHE_DIR="$XDG_CACHE_HOME/zsh"
export ZSH_STATE_DIR="$XDG_STATE_HOME/zsh"

# Keep PATH unique when nested shells are started.
typeset -U path PATH
path=("$HOME/.local/bin" $path)

# Shared editor defaults.
export EDITOR="${EDITOR:-nvim}"
export VISUAL="${VISUAL:-$EDITOR}"
export PATH="$HOME/go/bin:$PATH"

# Use bat for man pages when available; otherwise retain the shared less setup.
if command -v bat >/dev/null 2>&1; then
    export MANPAGER="sh -c 'col -bx | bat --language man --style=plain'"
    export MANROFFOPT="-c"
elif command -v batcat >/dev/null 2>&1; then
    export MANPAGER="sh -c 'col -bx | batcat --language man --style=plain'"
    export MANROFFOPT="-c"
fi
