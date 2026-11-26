#!/usr/bin/env bash
set -euo pipefail

runtime_dir="${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR is not set}/launcher"
socket="$runtime_dir/session.sock"
marker="$runtime_dir/popup-next"

if [[ ! -S "$socket" ]]; then
    printf 'Launcher popup: managed Kitty socket is missing: %s\n' "$socket" >&2
    exit 1
fi

# The mapping exists for the whole managed Kitty instance. Ignore it in Yazi
# so a Yazi Enter cannot leave a stale popup marker for the next fzf selection.
if ! kitten @ --to="unix:$socket" ls |
    jq -e 'any(.[]?.tabs[]?; .is_focused == true and .title == "Launcher")' >/dev/null; then
    exit 0
fi

# Record popup intent before asking the focused fzf process to accept its row.
(umask 077; : >"$marker")

if ! kitten @ --to="unix:$socket" send-text --match state:focused $'\r'; then
    rm -f -- "$marker"
    printf 'Launcher popup: could not send Enter through the managed Kitty session.\n' >&2
    exit 1
fi
