#!/usr/bin/env sh

if command -v fzf >/dev/null 2>&1; then
    fzf_height=60%
    if [ -n "${TERMUX_VERSION:-}" ]; then
        fzf_height=65%
    else
        case "${PREFIX:-}" in *com.termux/files/usr*) fzf_height=65% ;; esac
    fi

    fzf_defaults="
  --style=minimal --height=$fzf_height --layout=reverse --border=rounded --info=inline-right
  --color=fg:#9acb78,bg:#202A21,fg+:#c4e6a0,bg+:#344b32
  --color=hl:bold:#d6a45d,hl+:bold:#efc477
  --color=info:#c4e6a0,prompt:bold:#c4e6a0,pointer:bold:#c4e6a0
  --color=marker:bold:#c4e6a0,spinner:#9acb78,header:#9acb78
  --color=border:#58734a,label:#9acb78,query:#c4e6a0,gutter:-1
  "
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
