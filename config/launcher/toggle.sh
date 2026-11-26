#!/usr/bin/env bash
set -euo pipefail
LAUNCHER_DIR="$(cd -- "$(dirname -- "$0")" && pwd)"
for dependency in kitty hyprctl jq; do
    command -v "$dependency" >/dev/null 2>&1 || { printf 'Required command not found: %s\n' "$dependency" >&2; exit 127; }
done
address="$(hyprctl clients -j | jq -r '.[] | select(.class == "fzf-app-launcher") | .address' | head -n 1)"
if [[ -n "$address" ]]; then hyprctl dispatch closewindow "address:$address" >/dev/null; exit 0; fi
exec kitty \
    --class=fzf-app-launcher --title=ApplicationLauncher \
    --override initial_window_width=560 --override initial_window_height=320 \
    --override remember_window_size=no --override window_padding_width=4 \
    --override background_opacity=0.90 --override hide_window_decorations=yes \
    --override window_border_width=0 --override close_on_child_death=yes \
    bash "$LAUNCHER_DIR/launcher.sh"
