#!/usr/bin/env bash
set -euo pipefail

[[ $# -eq 1 && -n "$1" ]] || {
    printf 'Usage: %s DESKTOP_ID\n' "$0" >&2
    exit 2
}

command -v hyprctl >/dev/null 2>&1 || {
    printf 'Hyprland popup launch requires hyprctl.\n' >&2
    exit 127
}

# Desktop IDs normally need no quoting, but keep unusual valid IDs safe when
# they are passed through Hyprland's shell-based exec dispatcher.
printf -v desktop_id '%q' "$1"

exec hyprctl dispatch exec "[float; size 900 600; center; dimaround] gtk-launch $desktop_id"
