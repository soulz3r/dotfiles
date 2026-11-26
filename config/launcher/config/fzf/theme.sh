#!/usr/bin/env bash
# Hackerman palette, scoped to this fzf launcher instance.
FZF_LAUNCHER_OPTS=(
    --no-bold --layout=reverse --height=100% --border=none --padding=0
    --info=hidden --header='Enter open  ·  Esc reload' --prompt='  '
    --pointer='▌' --marker='▌' --delimiter=$'\t' --with-nth=1 --accept-nth=2
    --color='fg:#ddf7ff,bg:#0B0C16,fg+:#ddf7ff,bg+:#1f253a,hl:#4fe88f,hl+:#82FB9C,pointer:#82FB9C,prompt:#82FB9C,info:#6a6e95,marker:#50f872,header:#b5c5db'
)
