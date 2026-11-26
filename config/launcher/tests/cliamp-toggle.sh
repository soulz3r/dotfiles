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
export HYPRCTL_HIDDEN="$temporary_dir/hidden"
export KITTEN_ACTIONS="$temporary_dir/kitten-actions"
export CLIAMP_SOCKET="$runtime_dir/launcher/cliamp.sock"

cat >"$mock_bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
case "$1" in
    -j)
        if [[ -e "$HYPRCTL_LAUNCHED" ]]; then
            hidden=false
            [[ ! -e "$HYPRCTL_HIDDEN" ]] || hidden=true
            printf '[{"address":"0xcliamp","class":"kitty","initialTitle":"CLIamp","mapped":true,"hidden":%s}]\n' "$hidden"
        else
            printf '[]\n'
        fi
        ;;
    dispatch)
        printf '%s\n' "$2" >>"$HYPRCTL_ACTIONS"
        if [[ "$2" == *"hl.dsp.exec_cmd("* ]]; then
            : >"$HYPRCTL_LAUNCHED"
            mkdir -p "$(dirname "$CLIAMP_SOCKET")"
            : >"$CLIAMP_SOCKET"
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
    if [[ "$*" == *"--action=hide"* ]]; then
        : >"$HYPRCTL_HIDDEN"
    else
        rm -f -- "$HYPRCTL_HIDDEN"
    fi
    exit 0
fi
if [[ "$*" == *" ls" ]]; then
    [[ -e "$CLIAMP_SOCKET" ]]
    exit $?
fi
exit 2
MOCK

chmod +x "$mock_bin/"*

bash "$LAUNCHER_HOME/bin/toggle-cliamp"
grep -Fq -- '--listen-on unix:' "$HYPRCTL_ACTIONS"
grep -Fq -- '--class launcher-cliamp --title CLIamp cliamp' "$HYPRCTL_ACTIONS"
[[ "$(cat "$runtime_dir/launcher/cliamp.visible")" == 1 ]]
printf 'PASS CLIamp starts with a private Kitty control socket\n'

: >"$HYPRCTL_ACTIONS"
bash "$LAUNCHER_HOME/bin/toggle-cliamp"
grep -Fq -- 'resize-os-window --action=hide' "$KITTEN_ACTIONS"
[[ "$(cat "$runtime_dir/launcher/cliamp.visible")" == 0 ]]
! grep -Fq -- 'resizeactive exact 900 600' "$HYPRCTL_ACTIONS"
printf 'PASS CLIamp hides without stopping its process\n'

: >"$HYPRCTL_ACTIONS"
bash "$LAUNCHER_HOME/bin/toggle-cliamp"
grep -Fq -- 'resize-os-window --action=show' "$KITTEN_ACTIONS"
grep -Fq -- 'focuswindow address:0xcliamp' "$HYPRCTL_ACTIONS"
grep -Fq -- 'resizeactive exact 900 600' "$HYPRCTL_ACTIONS"
grep -Fq -- 'centerwindow' "$HYPRCTL_ACTIONS"
[[ "$(cat "$runtime_dir/launcher/cliamp.visible")" == 1 ]]
printf 'PASS CLIamp waits for a mapped visible client before restoring 900x600 geometry\n'
