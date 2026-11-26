#!/usr/bin/env bash
set -euo pipefail

if ! command -v zen-browser >/dev/null 2>&1; then
    printf 'Zen Browser executable not found: zen-browser\n' >&2
    exit 127
fi

if [[ $# -lt 1 ]]; then
    printf 'No file was passed to Zen Browser\n' >&2
    exit 2
fi

exec zen-browser --private-window "$@"
