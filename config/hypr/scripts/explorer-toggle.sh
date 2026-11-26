#!/usr/bin/env bash
set -euo pipefail

# Toggle the dedicated Yazi Explorer window without touching other Kitty windows.
if pgrep -f 'kitty.*--class=explorer' >/dev/null; then
    pkill -f 'kitty.*--class=explorer'
    exit 0
fi

exec kitty \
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
    yazi
