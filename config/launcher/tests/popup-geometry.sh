#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
temporary_dir="$(mktemp -d)"
trap 'rm -rf -- "$temporary_dir"' EXIT

mock_bin="$temporary_dir/bin"
mkdir -p "$mock_bin"
export PATH="$mock_bin:$PATH"
export HYPRCTL_ACTIONS="$temporary_dir/actions"
export MONITOR_FIXTURE="$temporary_dir/monitor.json"

cat >"$mock_bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
case "$1" in
    -j)
        case "$2" in
            clients)
                printf '[{"address":"0xpopup","class":"kitty","initialClass":"kitty","initialTitle":"Herdr","monitor":0}]\n'
                ;;
            monitors)
                cat "$MONITOR_FIXTURE"
                ;;
            *)
                exit 2
                ;;
        esac
        ;;
    dispatch)
        printf '%s\n' "$2" >>"$HYPRCTL_ACTIONS"
        ;;
    *)
        exit 2
        ;;
esac
MOCK
chmod +x "$mock_bin/hyprctl"

printf '[{"id":0,"x":0,"y":0,"width":1920,"height":1080,"scale":1,"transform":0}]\n' >"$MONITOR_FIXTURE"
bash "$LAUNCHER_HOME/integrations/hyprland/resize-popup.sh" launcher-herdr Herdr
grep -Fq -- 'resizewindowpixel exact 1920 1080,address:0xpopup' "$HYPRCTL_ACTIONS"
grep -Fq -- 'movewindowpixel exact 0 0,address:0xpopup' "$HYPRCTL_ACTIONS"
printf 'PASS popup geometry targets the matching Kitty window by address\n'

: >"$HYPRCTL_ACTIONS"
printf '[{"id":0,"x":-1920,"y":0,"width":1920,"height":1080,"scale":1.5,"transform":1}]\n' >"$MONITOR_FIXTURE"
bash "$LAUNCHER_HOME/integrations/hyprland/resize-popup.sh" launcher-herdr Herdr
grep -Fq -- 'resizewindowpixel exact 720 1280,address:0xpopup' "$HYPRCTL_ACTIONS"
grep -Fq -- 'movewindowpixel exact -1920 0,address:0xpopup' "$HYPRCTL_ACTIONS"
printf 'PASS popup geometry handles scaled and rotated monitors\n'
