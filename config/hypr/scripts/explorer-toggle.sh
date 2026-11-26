#!/usr/bin/env bash
set -euo pipefail

for dependency in kitty hyprctl jq pgrep pkill; do
    if ! command -v "$dependency" >/dev/null 2>&1; then
        printf 'Required command not found: %s\\n' "$dependency" >&2
        exit 127
    fi
done

# Toggle only the dedicated Explorer Kitty process. The app launcher has its
# own class and process, so the two workflows never close or resize each other.
if pgrep -f 'kitty.*--class=explorer' >/dev/null; then
    pkill -f 'kitty.*--class=explorer'
    exit 0
fi

# Launch Explorer independently from the fzf application launcher.
kitty \
    --class=explorer \
    --title=Explorer \
    --override initial_window_width=900 \
    --override initial_window_height=600 \
    --override remember_window_size=no \
    --override window_padding_width=8 \
    --override background_opacity=0.78 \
    --override hide_window_decorations=yes \
    --override window_border_width=0 \
    --override close_on_child_death=yes \
    yazi >/dev/null 2>&1 &

kitty_pid=$!

# Identify this exact Kitty window by the PID we just launched. This avoids
# depending on WM_CLASS/app_id matching, which can vary on Wayland.
explorer_address=""
for _ in {1..60}; do
    explorer_address="$(hyprctl clients -j |
        jq -r --argjson pid "$kitty_pid" '.[] | select(.pid == $pid) | .address' |
        head -n 1)"

    [[ -n "$explorer_address" ]] && break
    kill -0 "$kitty_pid" 2>/dev/null || break
    sleep 0.1
done

if [[ -z "$explorer_address" ]]; then
    printf 'Explorer Kitty window did not appear. Check: hyprctl clients -j\\n' >&2
    exit 1
fi

# Apply popup geometry to this Explorer window only. The launcher keeps its
# own independent sizing and normal application-launch behavior.
hyprctl dispatch setfloating "address:$explorer_address" >/dev/null
hyprctl dispatch resizewindowpixel "exact 900 600,address:$explorer_address" >/dev/null
hyprctl dispatch focuswindow "address:$explorer_address" >/dev/null
hyprctl dispatch centerwindow >/dev/null
