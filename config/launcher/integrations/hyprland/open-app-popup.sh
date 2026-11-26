#!/usr/bin/env bash
set -euo pipefail

[[ $# -ge 1 && -n "$1" ]] || {
    printf 'Usage: %s DESKTOP_ID [ARG...]\n' "$0" >&2
    exit 2
}

desktop_id="$1"
shift

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# applications.sh deliberately removes the .desktop suffix from desktop IDs.
# Extra arguments are forwarded so Yazi can use this exact launch route for files.
case "$desktop_id" in
    zen|zen-browser)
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

        # Give each popup its own temporary profile and force a separate
        # browser process. Hyprland can then apply floating rules on first map,
        # even while the user's regular Zen instance is already running.
        runtime_dir="${XDG_RUNTIME_DIR:-/tmp}"
        profile_dir="$(mktemp -d "$runtime_dir/launcher-zen-popup.XXXXXX")"
        chmod 700 "$profile_dir"
        export POPUP_CLEANUP_DIR="$profile_dir"

        exec bash "$script_dir/open-popup.sh" "$browser" --no-remote --profile "$profile_dir" --private-window "$@"
        ;;
    org.gnome.Nautilus|nautilus)
        command -v nautilus >/dev/null 2>&1 || {
            printf 'Nautilus executable not found.\n' >&2
            exit 127
        }
        exec bash "$script_dir/open-popup.sh" nautilus --new-window "$@"
        ;;
    *)
        exec bash "$script_dir/open-popup.sh" gtk-launch "$desktop_id" "$@"
        ;;
esac
