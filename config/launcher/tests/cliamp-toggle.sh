#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
temporary_dir="$(mktemp -d)"
trap 'rm -rf -- "$temporary_dir"' EXIT

mock_bin="$temporary_dir/bin"
mkdir -p "$mock_bin"

cat >"$mock_bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
case "$1" in
    -j)
        if [[ -e "$HYPRCTL_LAUNCHED" ]]; then
            printf '[{"address":"0xcliamp","class":"launcher-cliamp"}]\n'
        else
            printf '[]\n'
        fi
        ;;
    dispatch)
        printf '%s\n' "$2" >>"$HYPRCTL_ACTIONS"
        if [[ "$2" == *"hl.dsp.exec_cmd("* ]]; then
            : >"$HYPRCTL_LAUNCHED"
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
printf '%s\n' "$*" >>"$KITTY_ACTIONS"
MOCK

cat >"$mock_bin/cliamp" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK

chmod +x "$mock_bin/"*
export PATH="$mock_bin:$PATH"
export HYPRCTL_ACTIONS="$temporary_dir/hypr-actions"
export HYPRCTL_LAUNCHED="$temporary_dir/launched"
export KITTY_ACTIONS="$temporary_dir/kitty-actions"

# First invocation creates a dedicated popup, moves it silently to its own
# special workspace, then reveals that workspace.
bash "$LAUNCHER_HOME/bin/toggle-cliamp"
grep -Fq -- 'kitty --class launcher-cliamp --title CLIamp cliamp' "$HYPRCTL_ACTIONS"
grep -Fq -- 'hl.dsp.focus({ window = '\''address:0xcliamp'\'' })' "$HYPRCTL_ACTIONS"
grep -Fq -- 'movetoworkspacesilent special:cliamp,address:0xcliamp' "$HYPRCTL_ACTIONS"
grep -Fqx -- 'togglespecialworkspace cliamp' "$HYPRCTL_ACTIONS"
grep -Fq -- '--class launcher-cliamp --title CLIamp' "$KITTY_ACTIONS"
printf 'PASS CLIamp starts in a dedicated floating Kitty window and special workspace\n'

# A second invocation only toggles visibility. It must not launch a new process.
: >"$HYPRCTL_ACTIONS"
: >"$KITTY_ACTIONS"
bash "$LAUNCHER_HOME/bin/toggle-cliamp"
[[ ! -s "$KITTY_ACTIONS" ]]
[[ "$(grep -Fc 'togglespecialworkspace cliamp' "$HYPRCTL_ACTIONS")" -eq 1 ]]
! grep -Fq -- 'hl.dsp.exec_cmd(' "$HYPRCTL_ACTIONS"
printf 'PASS CLIamp toggle preserves the existing process\n'
