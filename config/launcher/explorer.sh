#!/usr/bin/env bash
set -euo pipefail
LAUNCHER_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
for dependency in kitty yazi hyprctl jq; do
    command -v "$dependency" >/dev/null 2>&1 || { printf 'Required command not found: %s\n' "$dependency" >&2; exit 127; }
done
address="$(hyprctl clients -j | jq -r '.[] | select(.class == "explorer") | .address' | head -n 1)"
if [[ -n "$address" ]]; then hyprctl dispatch closewindow "address:$address" >/dev/null; exit 0; fi

# Yazi uses this project's config, never the global ~/.config/yazi directory.
YAZI_CONFIG_HOME="$LAUNCHER_DIR/yazi" kitty \
    --class=explorer --title=Explorer \
    --override initial_window_width=900 --override initial_window_height=600 \
    --override remember_window_size=no --override window_padding_width=8 \
    --override background_opacity=0.86 --override hide_window_decorations=yes \
    --override window_border_width=0 --override close_on_child_death=yes \
    yazi >/dev/null 2>&1 &
kitty_pid=$!
explorer_address=""
for _ in {1..60}; do
    explorer_address="$(hyprctl clients -j | jq -r --argjson pid "$kitty_pid" '.[] | select(.pid == $pid and .class == "explorer") | .address' | head -n 1)"
    [[ -n "$explorer_address" ]] && break
    kill -0 "$kitty_pid" 2>/dev/null || break
    sleep 0.1
done
if [[ -z "$explorer_address" ]]; then
    printf 'Explorer window did not appear. Check: hyprctl clients -j\n' >&2
    kill "$kitty_pid" 2>/dev/null || true
    exit 1
fi
hyprctl dispatch setfloating "address:$explorer_address" >/dev/null
hyprctl dispatch resizewindowpixel "exact 900 600,address:$explorer_address" >/dev/null
hyprctl dispatch centerwindow "address:$explorer_address" >/dev/null
hyprctl dispatch focuswindow "address:$explorer_address" >/dev/null
