#!/usr/bin/env bash
set -euo pipefail

# Support both the native/AUR desktop entry and the Flatpak desktop entry.
launch_spotify() {
    gtk-launch spotify >/dev/null 2>&1 || gtk-launch com.spotify.Client >/dev/null 2>&1
}

# Launch Spotify if its window does not exist yet.
if ! hyprctl clients -j | grep -q '"class": "Spotify"'; then
    launch_spotify >/dev/null 2>&1 &

    # Wait for the window rule to catch the newly-created Spotify window.
    for _ in {1..50}; do
        if hyprctl clients -j | grep -q '"class": "Spotify"'; then
            break
        fi
        sleep 0.1
    done
fi

# Show or hide Spotify's dedicated special workspace.
hyprctl dispatch togglespecialworkspace spotify
