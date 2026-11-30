#!/usr/bin/env bash
set -euo pipefail

[[ $# -ge 1 && -n "$1" ]] || {
    printf 'Usage: %s DESKTOP_ID [ARG...]\n' "$0" >&2
    exit 2
}

desktop_id="$1"
shift

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if [[ "$desktop_id" == "zen" ]]; then
    browser="${LAUNCHER_BROWSER:-/opt/zen-browser-bin/zen-bin}"
    profile="${XDG_DATA_HOME:-$HOME/.local/share}/zen-popup-profile"

    [[ -x "$browser" ]] || {
        printf 'Zen browser executable not found: %s\n' "$browser" >&2
        exit 127
    }

    mkdir -p "$profile"

    exec bash "$script_dir/open-popup.sh" \
        "$browser" --no-remote --profile "$profile" --private-window "$@"
fi

# Nautilus accepts --new-window directly and avoids desktop-entry forwarding.
if [[ "$desktop_id" == "org.gnome.Nautilus" || "$desktop_id" == "nautilus" ]]; then
    exec bash "$script_dir/open-popup.sh" nautilus --new-window "$@"
fi

# Launch every other GUI application through the same desktop-entry route.
# Extra arguments are forwarded so Yazi can open files with that application.
exec bash "$script_dir/open-popup.sh" gtk-launch "$desktop_id" "$@"
