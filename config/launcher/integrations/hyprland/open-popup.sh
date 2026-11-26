#!/usr/bin/env bash
set -euo pipefail

[[ $# -gt 0 && -n "$1" ]] || {
    printf 'Usage: %s COMMAND [ARG... ]\n' "$0" >&2
    exit 2
}

for dependency in hyprctl jq; do
    command -v "$dependency" >/dev/null 2>&1 || {
        printf 'Floating popup launch requires %s.\n' "$dependency" >&2
        exit 127
    }
done

# Snapshot existing windows. Some applications hand the launch request to an
# already-running process, so exec-time PID rules alone cannot float the new
# window reliably.
declare -A existing_windows=()
while IFS= read -r address; do
    [[ -n "$address" ]] && existing_windows["$address"]=1
done < <(hyprctl -j clients | jq -r '.[].address // empty')

# Quote arguments for Hyprland's exec dispatcher. Window geometry is
# applied to the resulting client below; Lua dispatchers cannot be passed to
# `hyprctl dispatch` as though they were dispatcher names.
printf -v command_line '%q ' "$@"
command_line="${command_line% }"

hyprctl dispatch exec "$command_line" >/dev/null

# Find the newly-created client even when the app reused an existing process.
new_address=""
for ((attempt = 0; attempt < 80; attempt++)); do
    while IFS= read -r address; do
        if [[ -n "$address" && -z "${existing_windows[$address]+x}" ]]; then
            new_address="$address"
            break
        fi
    done < <(hyprctl -j clients | jq -r '.[].address // empty')

    [[ -n "$new_address" ]] && break
    sleep 0.1
done

if [[ -z "$new_address" ]]; then
    printf 'Popup launch did not create a new Hyprland window; geometry was not applied.\n' >&2
    exit 1
fi

# Apply geometry to the actual client, not the short-lived launcher process.
hyprctl dispatch focuswindow "address:$new_address" >/dev/null
hyprctl dispatch setfloating "address:$new_address" >/dev/null
hyprctl dispatch resizeactive "exact 900 600" >/dev/null
hyprctl dispatch centerwindow >/dev/null
