if command -v bat >/dev/null 2>&1; then
    export _FZF_PREVIEW_CMD='bat --color=always --style=plain,numbers --line-range=:500 {}'
    export FZF_CTRL_T_OPTS="--preview '$_FZF_PREVIEW_CMD'"
elif command -v batcat >/dev/null 2>&1; then
    export _FZF_PREVIEW_CMD='batcat --color=always --style=plain,numbers --line-range=:500 {}'
    export FZF_CTRL_T_OPTS="--preview '$_FZF_PREVIEW_CMD'"
fi

if command -v fzf >/dev/null 2>&1; then
    eval "$(fzf --zsh)"
fi

# Insert a selected file without exposing hidden files in this picker.
_fzf_file_no_hidden() {
    local source_command selected
    source_command="${FZF_DEFAULT_COMMAND/--hidden /}"
    selected=$(eval "${source_command:-find . -type f}" | fzf \
        --preview "${_FZF_PREVIEW_CMD:-}") || return
    LBUFFER+="${(q)selected}"
    zle reset-prompt
}
zle -N _fzf_file_no_hidden
