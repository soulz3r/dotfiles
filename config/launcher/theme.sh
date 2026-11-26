#!/usr/bin/env bash

# Launcher-only fzf appearance.
# Keep this separate from the shell's global FZF_DEFAULT_OPTS.

FZF_LAUNCHER_OPTS=(
    --no-bold
    --layout=reverse
    --height=100%
    --info=hidden
    --prompt='> '
    --delimiter=$'\t'
    --with-nth=1
    --accept-nth=2
    --color='fg:#9acb78,bg:#090d08,fg+:#c4e6a0,bg+:#24391d,hl:#79a85b,hl+:#c4e6a0,pointer:#c4e6a0,prompt:#d6a45d,info:#58734a,marker:#efc477'
)
