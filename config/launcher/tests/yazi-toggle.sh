#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
temporary_dir="$(mktemp -d)"
trap 'rm -rf -- "$temporary_dir"' EXIT

mock_bin="$temporary_dir/bin"
runtime_dir="$temporary_dir/runtime"
mkdir -p "$mock_bin" "$runtime_dir"
chmod 700 "$runtime_dir"

export PATH="$mock_bin:$PATH"
export XDG_RUNTIME_DIR="$runtime_dir"
export HYPRCTL_ACTIONS="$temporary_dir/hypr-actions"
export HYPRCTL_LAUNCHED="$temporary_dir/launched"
export KITTEN_ACTIONS="$temporary_dir/kitten-actions"
export YAZI_SOCKET="$runtime_dir/launcher/yazi.sock"

cat >"$mock_bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
case "$1" in
    -j)
        if [[ -e "$HYPRCTL_LAUNCHED" ]]; then
            printf '[{"address":"0xyazi","class":"kitty","initialTitle":"Yazi"}]\n'
        else
            printf '[]\n'
        fi
        ;;
    dispatch)
        printf '%s\n' "$2" >>"$HYPRCTL_ACTIONS"
        if [[ "$2" == *"--class launcher-yazi"* ]]; then
            : >"$HYPRCTL_LAUNCHED"
            mkdir -p "$(dirname "$YAZI_SOCKET")"
            : >"$YAZI_SOCKET"
        fi
        ;;
    *)
        printf 'Unexpected hyprctl arguments: %s\n' "$*" >&2
        exit 2
        ;;
esac
MOCK

cat >"$mock_bin/jq" <<'MOCK'
#!/usr/bin/env bash
input="$(cat)"
if [[ "$input" == *"0xyazi"* ]]; then
    printf '0xyazi\n'
fi
MOCK

cat >"$mock_bin/kitty" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK

cat >"$mock_bin/yazi" <<'MOCK'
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
    [[ -e "$YAZI_SOCKET" ]]
    exit $?
fi
exit 2
MOCK

chmod +x "$mock_bin/"*

bash "$LAUNCHER_HOME/bin/toggle-yazi"
grep -Fq -- '--listen-on unix:' "$HYPRCTL_ACTIONS"
grep -Fq -- '--class launcher-yazi --title Yazi' "$HYPRCTL_ACTIONS"
grep -Fq -- '/bin/explorer /home/' "$HYPRCTL_ACTIONS"
[[ "$(cat "$runtime_dir/launcher/yazi.visible")" == 1 ]]
printf 'PASS Yazi starts in an independent Kitty window with a private socket\n'

: >"$HYPRCTL_ACTIONS"
bash "$LAUNCHER_HOME/bin/toggle-yazi"
grep -Fq -- 'resize-os-window --action=hide' "$KITTEN_ACTIONS"
[[ "$(cat "$runtime_dir/launcher/yazi.visible")" == 0 ]]
[[ ! -s "$HYPRCTL_ACTIONS" ]]
printf 'PASS Yazi hides without terminating its process\n'

: >"$HYPRCTL_ACTIONS"
bash "$LAUNCHER_HOME/bin/toggle-yazi"
grep -Fq -- 'resize-os-window --action=show' "$KITTEN_ACTIONS"
[[ "$(cat "$runtime_dir/launcher/yazi.visible")" == 1 ]]
[[ ! -s "$HYPRCTL_ACTIONS" ]]
printf 'PASS Yazi restores the same window without relaunching\n'
