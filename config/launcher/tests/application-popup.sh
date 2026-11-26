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
if [[ "$1" == "-j" && "$2" == "clients" ]]; then
    count=0
    [[ -f "$HYPRCTL_COUNT" ]] && read -r count <"$HYPRCTL_COUNT"
    count=$((count + 1))
    printf '%s\n' "$count" >"$HYPRCTL_COUNT"
    if (( count == 1 )); then
        printf '[{"address":"0xold"}]\n'
    else
        printf '[{"address":"0xnew"},{"address":"0xold"}]\n'
    fi
else
    printf '%s\n' "$*" >>"$HYPRCTL_ACTIONS"
fi
MOCK
chmod +x "$mock_bin"

export PATH="$mock_bin:$PATH"
export HYPRCTL_COUNT="$temporary_dir/count"
export HYPRCTL_ACTIONS="$temporary_dir/actions"
export LAUNCHER_BROWSER=/opt/zen-browser-bin/zen-bin

# These are the exact IDs emitted by lib/applications.sh (without .desktop).
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" zen

grep -Fq -- 'dispatch exec /opt/zen-browser-bin/zen-bin --private-window' "$HYPRCTL_ACTIONS"
grep -Fq -- '--private-window' "$HYPRCTL_ACTIONS"
grep -Fq 'focuswindow address:0xnew' "$HYPRCTL_ACTIONS"
grep -Fq 'setfloating address:0xnew' "$HYPRCTL_ACTIONS"
grep -Fq 'resizeactive exact 900 600' "$HYPRCTL_ACTIONS"
grep -Fq 'centerwindow' "$HYPRCTL_ACTIONS"

: >"$HYPRCTL_ACTIONS"
rm -f "$HYPRCTL_COUNT"
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" org.gnome.Nautilus
grep -Fq -- '--new-window' "$HYPRCTL_ACTIONS"

grep -Fq -- '--expect=alt-enter' "$LAUNCHER_HOME/config/fzf/theme.sh"
grep -Fq 'key="${selection[0]:-}"' "$LAUNCHER_HOME/bin/launcher"
grep -Fq 'desktop_id="${selection[1]:-}"' "$LAUNCHER_HOME/bin/launcher"
grep -Fq '[[ "$key" == alt-enter ]]' "$LAUNCHER_HOME/bin/launcher"
if grep -Fq 'remote_control_script' "$LAUNCHER_HOME/kitty.conf"; then
    printf 'FAIL obsolete Kitty popup mapping remains\\n' >&2
    exit 1
fi
if grep -Fq 'popup-next' "$LAUNCHER_HOME/bin/launcher"; then
    printf 'FAIL obsolete popup marker handoff remains\\n' >&2
    exit 1
fi

printf 'PASS launcher desktop IDs route Zen to a private window\n'
printf 'PASS launcher desktop IDs route Nautilus to a new window\n'
printf 'PASS popup geometry targets the newly-created client\n'
printf 'PASS native fzf Alt+Enter selects the popup launch path\n'
