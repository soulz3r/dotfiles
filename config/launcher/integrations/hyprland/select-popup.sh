#!/usr/bin/env bash
set -euo pipefail

runtime_dir="\${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR is not set}/launcher"
socket="$runtime_dir/session.sock"
marker="$runtime_dir/popup-next"

# Record popup intent before submitting ordinary Enter to the focused fzf.
[[ -S "$socket" ]] || exit 0
: >"$marker"
chmod 600 "$marker"

if ! kitten @ --to="unix:$socket" send-text --match state:focused $'\r'; then
    rm -f -- "$marker"
    exit 1
fi
