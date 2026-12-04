if command -v bat >/dev/null 2>&1; then
    export FZF_CTRL_T_OPTS="--preview 'bat --color=always --style=plain,numbers --line-range=:500 {}'"
elif command -v batcat >/dev/null 2>&1; then
    export FZF_CTRL_T_OPTS="--preview 'batcat --color=always --style=plain,numbers --line-range=:500 {}'"
fi

if command -v fzf >/dev/null 2>&1; then
    eval "$(fzf --bash)"
fi
