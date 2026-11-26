#!/usr/bin/env bash
set -euo pipefail

[[ $# -ge 1 && -n "$1" ]] || {
    printf 'Usage: %s DESKTOP_ID [ARG...]\n' "$0" >&2
    exit 2
}

desktop_id="$1"
shift

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# Launch every GUI application through the same desktop-entry route.
# Extra arguments are forwarded so Yazi can open files with that application.
exec bash "$script_dir/open-popup.sh" gtk-launch "$desktop_id" "$@"
