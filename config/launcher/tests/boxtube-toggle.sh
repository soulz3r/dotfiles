#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
temporary_dir="$(mktemp -d)"
trap 'rm -rf -- "$temporary_dir"' EXIT

mock_bin="$temporary_dir/bin"
runtime_dir="$temporary_dir/runtime"
data_home="$temporary_dir/data"
mkdir -p "$mock_bin" "$runtime_dir" "$data_home/boxtube/.venv/bin"
chmod 700 "$runtime_dir"
: >"$data_home/boxtube/.venv/bin/boxtube"
chmod +x "$data_home/boxtube/.venv/bin/boxtube"

export PATH="$mock_bin:$PATH"
export HOME="$temporary_dir/home"
export XDG_DATA_HOME="$data_home"
export XDG_RUNTIME_DIR="$runtime_dir"
export HYPRCTL_ACTIONS="$temporary_dir/hypr-actions"
export HYPRCTL_LAUNCHED="$temporary_dir/launched"
export KITTEN_ACTIONS="$temporary_dir/kitten-actions"
export BOXTUBE_SOCKET="$runtime_dir/launcher/boxtube.sock"
mkdir -p "$HOME/.config/kitty"

cat >"$mock_bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
case "$1" in
    -j)
        case "$2" in
            clients)
                if [[ -e "$HYPRCTL_LAUNCHED" ]]; then
                    printf '[{"address":"0xboxtube","class":"kitty","initialClass":"kitty","initialTitle":"BoxTube","monitor":0}]\n'
                else
                    printf '[]\n'
                fi
                ;;
            monitors)
                printf '[{"id":0,"x":0,"y":0,"width":1920,"height":1080,"scale":1,"transform":0}]\n'
                ;;
            *)
                exit 2
                ;;
        esac
        ;;
    dispatch)
        printf '%s\n' "$2" >>"$HYPRCTL_ACTIONS"
        if [[ "$2" == *"--class launcher-boxtube"* ]]; then
            : >"$HYPRCTL_LAUNCHED"
            mkdir -p "$(dirname "$BOXTUBE_SOCKET")"
            : >"$BOXTUBE_SOCKET"
        fi
        ;;
    *)
        printf 'Unexpected hyprctl arguments: %s\n' "$*" >&2
        exit 2
        ;;
esac
MOCK

cat >"$mock_bin/kitty" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK

cat >"$mock_bin/kitten" <<'MOCK'
#!/usr/bin/env bash
if [[ "$*" == *" resize-os-window "* ]]; then
    printf '%s\n' "$*" >>"$KITTEN_ACTIONS"
    exit 0
fi
if [[ "$*" == *" ls" ]]; then
    [[ -e "$BOXTUBE_SOCKET" ]]
    exit $?
fi
exit 2
MOCK

chmod +x "$mock_bin/"*

bash "$LAUNCHER_HOME/bin/toggle-boxtube"
grep -Fq -- '--listen-on unix:' "$HYPRCTL_ACTIONS"
grep -Fq -- '--class launcher-boxtube --title BoxTube' "$HYPRCTL_ACTIONS"
grep -Fq -- '/boxtube/.venv/bin/boxtube' "$HYPRCTL_ACTIONS"
[[ "$(cat "$runtime_dir/launcher/boxtube.visible")" == 1 ]]
printf 'PASS BoxTube starts in an independent Kitty window with a private socket\n'

: >"$HYPRCTL_ACTIONS"
bash "$LAUNCHER_HOME/bin/toggle-boxtube"
grep -Fq -- 'resize-os-window --action=hide' "$KITTEN_ACTIONS"
[[ "$(cat "$runtime_dir/launcher/boxtube.visible")" == 0 ]]
[[ ! -s "$HYPRCTL_ACTIONS" ]]
printf 'PASS BoxTube hides without terminating playback\n'

: >"$HYPRCTL_ACTIONS"
bash "$LAUNCHER_HOME/bin/toggle-boxtube"
grep -Fq -- 'resize-os-window --action=show' "$KITTEN_ACTIONS"
grep -Fq -- 'resize-os-window --action=resize --unit=pixels --width 1920 --height 1080' "$KITTEN_ACTIONS"
[[ "$(cat "$runtime_dir/launcher/boxtube.visible")" == 1 ]]
grep -Fq -- 'resizewindowpixel exact 1920 1080,address:0xboxtube' "$HYPRCTL_ACTIONS"
grep -Fq -- 'movewindowpixel exact 0 0,address:0xboxtube' "$HYPRCTL_ACTIONS"
printf 'PASS BoxTube restores the same window and reapplies monitor geometry\n'
