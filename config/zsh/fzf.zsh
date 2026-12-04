# Zsh-specific fzf behavior. Shared Minmax colors and fzf initialization
# are provided by ~/.config/bash/fzf.

if command -v fd >/dev/null 2>&1; then
    export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
    export FZF_ALT_C_COMMAND='fd --type d --hidden --exclude .git'
elif command -v rg >/dev/null 2>&1; then
    export FZF_DEFAULT_COMMAND="rg --files --hidden -g '!.git'"
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
fi

if command -v bat >/dev/null 2>&1; then
    export _FZF_PREVIEW_CMD='bat --color=always --style=plain,numbers --line-range=:500 {}'
    export FZF_CTRL_T_OPTS="--preview '$_FZF_PREVIEW_CMD'"
fi

_fzf_file_no_hidden() {
    local command result
    command="${FZF_DEFAULT_COMMAND/--hidden /}"
    result=$(eval "${command:-find . -type f}" | fzf --preview "${_FZF_PREVIEW_CMD:-}") || return
    LBUFFER+="${(q)result}"
    zle reset-prompt
}
zle -N _fzf_file_no_hidden
