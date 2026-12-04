#!/usr/bin/env sh

if command -v fzf >/dev/null 2>&1; then
    _DOTFILES_FZF_HEIGHT=60%
    if [ -n "${TERMUX_VERSION:-}" ]; then
        _DOTFILES_FZF_HEIGHT=65%
    else
        case "${PREFIX:-}" in *com.termux/files/usr*) _DOTFILES_FZF_HEIGHT=65% ;; esac
    fi

    _DOTFILES_FZF_DEFAULTS="$(command cat "${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/tools/fzf/defaults")"
    _DOTFILES_FZF_DEFAULTS="$_DOTFILES_FZF_DEFAULTS --height=$_DOTFILES_FZF_HEIGHT"
    export FZF_DEFAULT_OPTS="$_DOTFILES_FZF_DEFAULTS ${FZF_DEFAULT_OPTS:-}"

    if command -v fd >/dev/null 2>&1; then
        : "${FZF_DEFAULT_COMMAND:=fd --type f --hidden --exclude .git}"
        : "${FZF_CTRL_T_COMMAND:=$FZF_DEFAULT_COMMAND}"
        : "${FZF_ALT_C_COMMAND:=fd --type d --hidden --exclude .git}"
        export FZF_DEFAULT_COMMAND FZF_CTRL_T_COMMAND FZF_ALT_C_COMMAND
    elif command -v rg >/dev/null 2>&1; then
        : "${FZF_DEFAULT_COMMAND:=rg --files --hidden -g '!.git'}"
        : "${FZF_CTRL_T_COMMAND:=$FZF_DEFAULT_COMMAND}"
        export FZF_DEFAULT_COMMAND FZF_CTRL_T_COMMAND
    fi
    unset _DOTFILES_FZF_HEIGHT _DOTFILES_FZF_DEFAULTS
fi
