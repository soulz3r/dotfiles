#!/usr/bin/env bash
set -euo pipefail

get_spotify_address() {
    hyprctl clients -j |
        jq -r '[.[] | select((.class // "" | ascii_downcase) == "spotify")][0].address // empty'
}

# Hyprland reports the special workspace currently shown on each monitor.
# Check the focused monitor instead of activeworkspace, which is not a
# reliable visibility test for an overlay/special workspace.
visible_special="$(hyprctl monitors -j |
    jq -r '.[] | select(.focused == true) | .specialWorkspace.name // empty')"

if [[ "$visible_special" == "special:spotify" ]]; then
    hyprctl dispatch togglespecialworkspace spotify
    exit 0
fi

address="$(get_spotify_address)"

if [[ -z "$address" ]]; then
    # Launch Spotify only when no existing window is available.
    (gtk-launch spotify || gtk-launch com.spotify.Client) >/dev/null 2>&1 &

    for _ in {1..80}; do
        sleep 0.1
        address="$(get_spotify_address)"
        [[ -n "$address" ]] && break
    done
fi

if [[ -z "$address" ]]; then
    printf 'Spotify window did not appear. Check its actual Hyprland class with: hyprctl clients -j\n' >&2
    exit 1
fi

# Keep and reuse the same Spotify window. Move it only if it is not already
# stored in the dedicated special workspace, then reveal that workspace.
spotify_workspace="$(hyprctl clients -j |
    jq -r --arg address "$address" '.[] | select(.address == $address) | .workspace.name // empty')"

if [[ "$spotify_workspace" != "special:spotify" ]]; then
    hyprctl dispatch movetoworkspace "special:spotify,address:$address" >/dev/null
fi

hyprctl dispatch togglespecialworkspace spotify
