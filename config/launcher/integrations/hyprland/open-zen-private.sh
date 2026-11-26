#!/usr/bin/env bash
set -euo pipefail

browser="${LAUNCHER_BROWSER:-zen-browser}"
command -v "$browser" >/dev/null 2>&1 || {
    printf 'Zen browser executable not found: %s\n' "$browser" >&2
    exit 127
}
command -v hyprctl >/dev/null 2>&1 || {
    printf 'Hyprland popup launch requires hyprctl.\n' >&2
    exit 127
}
[[ $# -gt 0 ]] || {
    printf 'No file was passed to the Zen opener.\n' >&2
    exit 2
}

# Quote each argument for Hyprland's shell-based exec dispatcher.
printf -v browser_arg '%q' "$browser"
command_line="$browser_arg --new-window --private-window"
for argument in "$@"; do
    printf -v quoted_arg '%q' "$argument"
    command_line+=" $quoted_arg"
done

# Apply popup geometry only to this Yazi-triggered Zen process. Normal Zen
# launches are no longer affected by a global class-based floating rule.
exec hyprctl dispatch exec "[float; size 900 600; center; dimaround] $command_line"
