#!/usr/bin/env bash
set -euo pipefail

browser="${LAUNCHER_BROWSER:-zen-browser}"
command -v "$browser" >/dev/null 2>&1 || {
    printf 'Zen browser executable not found: %s\n' "$browser" >&2
    exit 127
}
[[ $# -gt 0 ]] || {
    printf 'No file was passed to the Zen opener.\n' >&2
    exit 2
}

exec bash "$(dirname -- "$0")/open-popup.sh" "$browser" --new-window --private-window "$@"
