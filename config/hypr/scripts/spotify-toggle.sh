#!/usr/bin/env bash
set -euo pipefail

clients="$(hyprctl clients -j)"
spotify_exists() {
    jq -e 'any(.[]; (.class | ascii_downcase) == "spotify")' <<< "$clients" >/dev/null
}

spotify_visible() {
    hyprctl monitors -j |
        jq -e 'any(.[]; .specialWorkspace.name == "special:spotify")' >/dev/null
}

if ! spotify_exists; then
    # Support both native/AUR and Flatpak desktop entries.
    (gtk-launch spotify || gtk-launch com.spotify.Client) >/dev/null 2>&1 &

    # Wait until Hyprland knows about the new Spotify window.
    for _ in {1..60}; do
        clients="$(hyprctl clients -j)"
        if spotify_exists; then
            break
        fi
        sleep 0.1
    done

    # A workspace rule may have focused the special workspace automatically.
    # If it is already visible, leave it open instead of immediately hiding it.
    if spotify_visible; then
        exit 0
    fi
else
    # Refresh the client list before toggling an existing Spotify window.
    clients="$(hyprctl clients -j)"
fi

hyprctl dispatch togglespecialworkspace spotify
