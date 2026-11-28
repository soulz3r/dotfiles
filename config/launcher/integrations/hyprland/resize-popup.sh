#!/usr/bin/env bash
set -euo pipefail

[[ $# -ge 1 && -n "$1" ]] || {
    printf 'Usage: %s WINDOW_CLASS [INITIAL_TITLE]\n' "$0" >&2
    exit 2
}

for dependency in hyprctl jq; do
    command -v "$dependency" >/dev/null 2>&1 || {
        printf 'Popup geometry requires %s.\n' "$dependency" >&2
        exit 127
    }
done

window_class="$1"
initial_title="${2:-}"

# Kitty's Wayland app_id and initial class are not always the same as the
# requested --class. The initial title is a stable fallback for these apps.
window=""
for ((attempt = 0; attempt < 40; attempt++)); do
    window="$(hyprctl -j clients | jq -cer \
        --arg class "$window_class" \
        --arg title "$initial_title" '
        [
            .[] |
            select(
                (.class // "") == $class or
                (.initialClass // "") == $class or
                ($title != "" and (.initialTitle // "") == $title)
            )
        ][0] // empty |
        {address, monitor}
    ' 2>/dev/null)" && break
    sleep 0.05
done

[[ -n "$window" ]] || {
    printf 'Could not find popup window: %s\n' "$window_class" >&2
    exit 1
}

address="$(jq -er '.address' <<<"$window")"
monitor_id="$(jq -er '.monitor' <<<"$window")"

read -r monitor_x monitor_y monitor_width monitor_height < <(
    hyprctl -j monitors | jq -er --argjson id "$monitor_id" '
        .[] | select(.id == $id) |
        "\(.x) \(.y) \(((if (.transform % 2) == 1 then .height else .width end) / .scale) | floor) \(((if (.transform % 2) == 1 then .width else .height end) / .scale) | floor)"
    '
)

[[ "$monitor_x" =~ ^-?[0-9]+$ && "$monitor_y" =~ ^-?[0-9]+$ &&
    "$monitor_width" =~ ^[0-9]+$ && "$monitor_height" =~ ^[0-9]+$ ]] || {
    printf 'Invalid monitor geometry for popup: %s\n' "$window_class" >&2
    exit 1
}

# Target the window by address. resizeactive/moveactive depend on focus and
# can silently resize a different window if focus changes between dispatches.
hyprctl dispatch "resizewindowpixel exact $monitor_width $monitor_height,address:$address" >/dev/null
hyprctl dispatch "movewindowpixel exact $monitor_x $monitor_y,address:$address" >/dev/null
