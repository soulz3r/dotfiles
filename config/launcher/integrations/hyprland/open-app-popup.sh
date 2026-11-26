#!/usr/bin/env bash
set -euo pipefail

[[ $# -eq 1 && -n "$1" ]] || {
    printf 'Usage: %s DESKTOP_ID\n' "$0" >&2
    exit 2
}

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

case "$1" in
    zen.desktop|zen-browser.desktop)
        browser="${LAUNCHER_BROWSER:-}"
        if [[ -z "$browser" ]]; then
            if [[ -x /opt/zen-browser-bin/zen-bin ]]; then
                browser=/opt/zen-browser-bin/zen-bin
            else
                browser=zen-browser
            fi
        fi

        if [[ "$browser" == */* ]]; then
            [[ -x "$browser" ]] || {
                printf 'Zen browser executable not found: %s\n' "$browser" >&2
                exit 127
            }
        else
            command -v "$browser" >/dev/null 2>&1 || {
                printf 'Zen browser executable not found: %s\n' "$browser" >&2
                exit 127
            }
        fi

        # Use Zen's actual New Private Window action, not gtk-launch's default
        # desktop entry. This works when the main Zen process is already open.
        exec bash "$script_dir/open-popup.sh" "$browser" --private-window
        ;;
    org.gnome.Nautilus.desktop|nautilus.desktop)
        command -v nautilus >/dev/null 2>&1 || {
            printf 'Nautilus executable not found.\n' >&2
            exit 127
        }
        # Ask Nautilus for a distinct window so the popup helper can target it.
        exec bash "$script_dir/open-popup.sh" nautilus --new-window
        ;;
    *)
        exec bash "$script_dir/open-popup.sh" gtk-launch "$1"
        ;;
esac
