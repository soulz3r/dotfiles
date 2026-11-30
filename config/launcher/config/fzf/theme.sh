#!/usr/bin/env bash
# Koda palette, scoped to this fzf launcher instance.
FZF_LAUNCHER_OPTS=(
    --no-bold --layout=reverse --height=100% --border=none --padding=0
    --info=hidden --header='Enter open  ·  Esc reload' --prompt='  '
    --pointer='▌' --marker='▌' --delimiter=$'\t' --with-nth=1 --accept-nth=2
    --color='fg:#b0b0b0,bg:#101010,fg+:#ffffff,bg+:#272727,hl:#458ee6,hl+:#8ebeec,pointer:#86cd82,prompt:#d9ba73,info:#474747,marker:#86cd82,header:#777777,border:#272727,spinner:#5abfb5'
)
