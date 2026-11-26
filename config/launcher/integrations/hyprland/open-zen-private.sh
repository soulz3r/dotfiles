#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
browser="${LAUNCHER_BROWSER:-}"

if [[ -z "$browser" ]]; then
    if [[ -x /opt/zen-browser-bin/zen-bin ]]; then
        browser=/opt/zen-browser-bin/zen-bin
    else
        browser=zen-browser
    fi
fi

if [[ "$browser" == */* ]]; then
    [[ -x "$browser" ]] || {
        printf 'Zen browser executable not found: %s\n' "$browser" >&2
        exit 127
    }
else
    command -v "$browser" >/dev/null 2>&1 || {
        printf 'Zen browser executable not found: %s\n' "$browser" >&2
        exit 127
    }
fi

[[ $# -gt 0 ]] || {
    printf 'No file was passed to the Zen opener.\n' >&2
    exit 2
}

exec bash "$script_dir/open-popup.sh" "$browser" --new-window --private-window "$@"
