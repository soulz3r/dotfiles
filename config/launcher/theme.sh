#!/usr/bin/env bash
# These options belong only to this fzf instance.
FZF_LAUNCHER_OPTS=(
    --no-bold --layout=reverse --height=100% --border=rounded --padding=1,2
    --info=hidden --header='Enter launch  ·  Esc close' --prompt='  '
    --pointer='▌' --marker='▌' --delimiter=$'\t' --with-nth=1 --accept-nth=2
    --color='fg:#9acb78,bg:#090d08,fg+:#c4e6a0,bg+:#24391d,hl:#79a85b,hl+:#c4e6a0,pointer:#c4e6a0,prompt:#d6a45d,info:#58734a,marker:#efc477,border:#354a2d,header:#58734a'
)
