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

# Quote every argument before passing the command through Hyprland's shell.
printf -v command_line '%q ' "$@"
command_line="${command_line% }"

exec hyprctl dispatch exec "[float; size 900 600; center; dimaround] $command_line"
