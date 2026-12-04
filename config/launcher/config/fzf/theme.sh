#!/usr/bin/env bash
# Read the shared FZF defaults; launcher-specific CLI options below override layout.
_fzf_defaults_file="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/tools/fzf/defaults"
if [[ -r "$_fzf_defaults_file" && "${FZF_DEFAULT_OPTS:-}" != *'fg:#9acb78'* ]]; then
    export FZF_DEFAULT_OPTS="$(<"$_fzf_defaults_file") ${FZF_DEFAULT_OPTS:-}"
fi
unset _fzf_defaults_file

FZF_LAUNCHER_OPTS=(
    --layout=reverse --height=100% --border=none --padding=0
    --info=hidden --header='Enter open  ·  Esc reload' --prompt='  '
    --pointer='▌' --marker='▌' --delimiter=$'\t' --with-nth=1 --accept-nth=2
)
