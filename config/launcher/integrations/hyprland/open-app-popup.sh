#!/usr/bin/env bash
set -euo pipefail

[[ $# -eq 1 && -n "$1" ]] || {
    printf 'Usage: %s DESKTOP_ID\n' "$0" >&2
    exit 2
}

exec bash "$(dirname -- "$0")/open-popup.sh" gtk-launch "$1"
