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

cat >"$mock_bin/nautilus" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK

cat >"$mock_bin/zen-bin" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK

cat >"$mock_bin/kitten" <<'MOCK'
#!/usr/bin/env bash
if [[ "${*: -1}" == ls ]]; then
    cat "$KITTY_LS"
else
    printf '%s\n' "$*" >>"$KITTEN_ACTIONS"
    exit "${KITTEN_EXIT:-0}"
fi
MOCK

chmod +x "$mock_bin/hyprctl" "$mock_bin/kitten"

export PATH="$mock_bin:$PATH"
export HYPRCTL_COUNT="$temporary_dir/count"
export HYPRCTL_ACTIONS="$temporary_dir/actions"
export KITTEN_ACTIONS="$temporary_dir/kitten-actions"
export KITTY_LS="$temporary_dir/kitty-ls.json"
export LAUNCHER_BROWSER="$mock_bin/zen-bin"

# These are the exact IDs emitted by lib/applications.sh (without .desktop).
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" zen

grep -Fq -- "dispatch exec $LAUNCHER_BROWSER --private-window" "$HYPRCTL_ACTIONS"
grep -Fq -- '--private-window' "$HYPRCTL_ACTIONS"
grep -Fq 'focuswindow address:0xnew' "$HYPRCTL_ACTIONS"
grep -Fq 'setfloating address:0xnew' "$HYPRCTL_ACTIONS"
grep -Fq 'resizeactive exact 900 600' "$HYPRCTL_ACTIONS"
grep -Fq 'centerwindow' "$HYPRCTL_ACTIONS"

: >"$HYPRCTL_ACTIONS"
rm -f "$HYPRCTL_COUNT"
bash "$LAUNCHER_HOME/integrations/hyprland/open-app-popup.sh" org.gnome.Nautilus
grep -Fq -- '--new-window' "$HYPRCTL_ACTIONS"

# Exercise the Kitty-to-launcher handoff with a real Unix socket and a
# mocked kitten client. The helper must only act in the Launcher tab.
runtime_dir="$temporary_dir/runtime"
mkdir -p "$runtime_dir/launcher"
export XDG_RUNTIME_DIR="$runtime_dir"
python3 - "$runtime_dir/launcher/session.sock" <<'PY'
import socket
import sys

sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
sock.bind(sys.argv[1])
sock.close()
PY

printf '[{"tabs":[{"title":"Yazi","is_focused":true,"windows":[]}]}]\n' >"$KITTY_LS"
bash "$LAUNCHER_HOME/integrations/hyprland/select-popup.sh"
[[ ! -e "$runtime_dir/launcher/popup-next" ]]
[[ ! -s "$KITTEN_ACTIONS" ]]

printf '[{"tabs":[{"title":"Launcher","is_focused":true,"windows":[]}]}]\n' >"$KITTY_LS"
bash "$LAUNCHER_HOME/integrations/hyprland/select-popup.sh"
[[ -f "$runtime_dir/launcher/popup-next" ]]
grep -Fq -- 'send-text --match state:focused' "$KITTEN_ACTIONS"

# A failed socket send must remove the marker so a later normal Enter cannot
# accidentally become a popup launch.
rm -f "$runtime_dir/launcher/popup-next"
export KITTEN_EXIT=1
if bash "$LAUNCHER_HOME/integrations/hyprland/select-popup.sh"; then
    printf 'Popup handoff unexpectedly succeeded with a failing kitten client.\n' >&2
    exit 1
fi
[[ ! -e "$runtime_dir/launcher/popup-next" ]]

grep -Fq -- 'map shift+enter remote_control_script /usr/bin/bash -c' "$LAUNCHER_HOME/kitty.conf"
grep -Fq -- 'select-popup.sh' "$LAUNCHER_HOME/kitty.conf"
grep -Fq -- 'popup_marker="$runtime_dir/popup-next"' "$LAUNCHER_HOME/bin/launcher"
grep -Fq -- 'if [[ -e "$popup_marker" ]]' "$LAUNCHER_HOME/bin/launcher"
grep -Fq -- '--accept-nth=2' "$LAUNCHER_HOME/config/fzf/theme.sh"

if grep -Fq -- '--expect=alt-enter' "$LAUNCHER_HOME/config/fzf/theme.sh"; then
    printf 'FAIL obsolete native Alt+Enter handling remains\n' >&2
    exit 1
fi

printf 'PASS launcher desktop IDs route Zen to a private window\n'
printf 'PASS launcher desktop IDs route Nautilus to a new window\n'
printf 'PASS popup geometry targets the newly-created client\n'
printf 'PASS Kitty handoff only triggers in Launcher and cleans its marker\n'
printf 'PASS Shift+Enter mapping routes fzf selection through the socket handoff\n'
