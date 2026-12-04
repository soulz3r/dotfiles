#!/usr/bin/env sh

if command -v fzf >/dev/null 2>&1; then
    fzf_height=60%
    if [ -n "${TERMUX_VERSION:-}" ]; then
        fzf_height=65%
    else
        case "${PREFIX:-}" in *com.termux/files/usr*) fzf_height=65% ;; esac
    fi

    fzf_defaults="$(cat "$HOME/.config/dotfiles/tools/fzf/defaults")"
    fzf_defaults="$fzf_defaults --height=$fzf_height"
    export FZF_DEFAULT_OPTS="$fzf_defaults ${FZF_DEFAULT_OPTS:-}"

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
fi
