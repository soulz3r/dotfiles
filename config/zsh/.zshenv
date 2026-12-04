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
