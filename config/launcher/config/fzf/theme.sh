#!/usr/bin/env bash
# Options are private to this fzf instance.
FZF_LAUNCHER_OPTS=(
    --no-bold --layout=reverse --height=100% --border=none --padding=0
    --info=hidden --expect=alt-enter
    --header='Win+Space toggle  ·  Win+Q close  ·  Enter open  ·  Shift+Enter popup  ·  Esc reload' --prompt='  '
    --pointer='▌' --marker='▌' --delimiter=$'\t' --with-nth=1 --accept-nth=2
    --color='fg:#9acb78,bg:#090d08,fg+:#c4e6a0,bg+:#24391d,hl:#79a85b,hl+:#c4e6a0,pointer:#c4e6a0,prompt:#d6a45d,info:#58734a,marker:#efc477,header:#58734a'
)
