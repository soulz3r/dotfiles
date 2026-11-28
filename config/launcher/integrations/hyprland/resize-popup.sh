#!/usr/bin/env bash
set -euo pipefail

[[ $# -eq 1 && -n "$1" ]] || {
    printf 'Usage: %s WINDOW_CLASS\n' "$0" >&2
    exit 2
}

for dependency in hyprctl jq; do
    command -v "$dependency" >/dev/null 2>&1 || {
        printf 'Popup geometry requires %s.\n' "$dependency" >&2
        exit 127
    }
done

window_class="$1"

# Find the popup and use the monitor it actually belongs to, not a
# hard-coded resolution or whichever monitor happens to be focused.
window="$(hyprctl -j clients | jq -cer --arg class "$window_class" '
    [.[] | select(.class == $class)][0] |
    select(. != null) |
    {address, monitor}
')" || {
    printf 'Could not find popup window: %s\n' "$window_class" >&2
    exit 1
}

address="$(jq -r '.address' <<<"$window")"
monitor_id="$(jq -r '.monitor' <<<"$window")"

read -r monitor_x monitor_y monitor_width monitor_height < <(
    hyprctl -j monitors | jq -er --argjson id "$monitor_id" '
        .[] | select(.id == $id) |
        "\(.x) \(.y) \(((if (.transform % 2) == 1 then .height else .width end) / .scale) | floor) \(((if (.transform % 2) == 1 then .width else .height end) / .scale) | floor)"
')

[[ "$monitor_width" =~ ^[0-9]+$ && "$monitor_height" =~ ^[0-9]+$ ]] || {
    printf 'Invalid monitor dimensions for popup.\n' >&2
    exit 1
}

# Showing a Kitty OS window can restore its previous size. Reapply the
# monitor-sized floating geometry after the window is visible.
hyprctl dispatch "focuswindow address:$address" >/dev/null
hyprctl dispatch "resizeactive exact $monitor_width $monitor_height" >/dev/null
hyprctl dispatch "moveactive exact $monitor_x $monitor_y" >/dev/null
