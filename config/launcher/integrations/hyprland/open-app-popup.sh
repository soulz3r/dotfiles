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

        # Use Zen's New Private Window action, including when Zen is already
        # running. Do not route this through gtk-launch's default Exec entry.
        exec bash "$script_dir/open-popup.sh" "$browser" --new-window --private-window "$@"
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
