#!/usr/bin/env bash
# Minmax Phosphor palette, scoped to this fzf launcher instance.
FZF_LAUNCHER_OPTS=(
    --no-bold --layout=reverse --height=100% --border=none --padding=0
    --info=hidden --header='Enter open  ·  Esc reload' --prompt='  '
    --pointer='▌' --marker='▌' --delimiter=$'\t' --with-nth=1 --accept-nth=2
    --color='fg:#9acb78,bg:#202A21,fg+:#c4e6a0,bg+:#344b32,hl:#d6a45d,hl+:#efc477,pointer:#79a85b,prompt:#c4e6a0,info:#58734a,marker:#79a85b,header:#9acb78,border:#58734a,spinner:#b6bd78'
)
