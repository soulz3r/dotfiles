#!/usr/bin/env bash
# Minmax Phosphor terminal palette, matching the upstream fzf port.
FZF_LAUNCHER_OPTS=(
    --layout=reverse --height=100% --border=none --padding=0
    --info=hidden --header='Enter open  ·  Esc reload' --prompt='  '
    --pointer='▌' --marker='▌' --delimiter=$'\t' --with-nth=1 --accept-nth=2
    --color='fg:#9acb78,bg:#202A21,fg+:#c4e6a0,bg+:#344b32,hl:bold:#d6a45d,hl+:bold:#efc477,info:#c4e6a0,prompt:bold:#c4e6a0,pointer:bold:#c4e6a0,marker:bold:#c4e6a0,spinner:#9acb78,header:#9acb78,border:#58734a,label:#9acb78,query:#c4e6a0,gutter:#202A21'
)
