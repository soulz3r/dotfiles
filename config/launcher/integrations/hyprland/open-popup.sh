#!/usr/bin/env bash
set -euo pipefail

[[ $# -gt 0 && -n "$1" ]] || {
    printf 'Usage: %s COMMAND [ARG... ]\n' "$0" >&2
    exit 2
}

command -v hyprctl >/dev/null 2>&1 || {
    printf 'Floating popup launch requires hyprctl.\n' >&2
    exit 127
}

# Quote every argument for Hyprland's exec command.
printf -v command_line '%q ' "$@"
command_line="${command_line% }"

# Use the current Lua dispatcher API and supported window-rule effects.
exec hyprctl dispatch "hl.dsp.exec_cmd([[$command_line]], {
    float = true,
    size = { 900, 600 },
    center = true,
    dim_around = true
})"
