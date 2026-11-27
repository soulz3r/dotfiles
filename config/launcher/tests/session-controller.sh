#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
temporary_dir="$(mktemp -d)"
trap 'rm -rf -- "$temporary_dir"' EXIT

mock_bin="$temporary_dir/bin"
runtime_dir="$temporary_dir/runtime"
state_home="$temporary_dir/state"
mkdir -p "$mock_bin" "$runtime_dir" "$state_home"

cat >"$mock_bin/kitty" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK

cat >"$mock_bin/kitten" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$KITTY_TEST_LOG"
if [[ "${*: -1}" == ls ]]; then
    cat "$KITTY_TEST_TABS"
fi
MOCK
chmod +x "$mock_bin/kitty" "$mock_bin/kitten"

socket="$runtime_dir/launcher/session.sock"
mkdir -p "$(dirname -- "$socket")"
python3 - "$socket" <<'PY'
import socket
import sys

sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
sock.bind(sys.argv[1])
sock.close()
PY

export PATH="$mock_bin:$PATH"
export XDG_RUNTIME_DIR="$runtime_dir"
export XDG_STATE_HOME="$state_home"
export KITTY_TEST_LOG="$temporary_dir/kitten.log"
export KITTY_TEST_TABS="$temporary_dir/tabs.json"
: >"$KITTY_TEST_LOG"

state_file="$runtime_dir/launcher/session.state"

# A stale visible state must not hide the OS window when the Launcher tab is gone.
printf 'apps 1\n' >"$state_file"
cat >"$KITTY_TEST_TABS" <<'JSON'
[{"id":1,"tabs":[{"id":1,"title":"Pop Launcher","windows":[]}]}]
JSON
bash "$LAUNCHER_HOME/bin/launcherctl" apps

grep -Fq -- 'launch --type=tab --tab-title=Launcher' "$KITTY_TEST_LOG" || {
    printf 'Missing Launcher tab was not recreated.\n' >&2
    exit 1
}
grep -Fq -- '--action=show' "$KITTY_TEST_LOG" || {
    printf 'OS window was not shown after recreating Launcher.\n' >&2
    exit 1
}
[[ "$(cat "$state_file")" == "apps 1" ]]

# If the Launcher tab exists and is marked visible, toggling it hides the window.
: >"$KITTY_TEST_LOG"
printf 'apps 1\n' >"$state_file"
cat >"$KITTY_TEST_TABS" <<'JSON'
[{"id":1,"tabs":[{"id":1,"title":"Launcher","windows":[]}]}]
JSON
bash "$LAUNCHER_HOME/bin/launcherctl" apps

grep -Fq -- '--action=hide' "$KITTY_TEST_LOG" || {
    printf 'Existing visible Launcher tab did not hide the OS window.\n' >&2
    exit 1
}
if grep -Fq -- ' launch ' "$KITTY_TEST_LOG"; then
    printf 'Controller launched a duplicate tab instead of hiding.\n' >&2
    exit 1
fi
[[ "$(cat "$state_file")" == "apps 0" ]]

printf 'PASS session controller recovers missing tabs and toggles existing tabs\n'

# Pop Launcher gets its own tab and launches the GUI-only mode.
: >"$KITTY_TEST_LOG"
printf 'popup 0\n' >"$state_file"
cat >"$KITTY_TEST_TABS" <<'JSON'
[{"id":1,"tabs":[{"id":1,"title":"Launcher","windows":[]},{"id":2,"title":"Pop Launcher","windows":[]}]}]
JSON
bash "$LAUNCHER_HOME/bin/launcherctl" popup

grep -Fq -- 'launch --type=tab --tab-title=Pop Launcher' "$KITTY_TEST_LOG" || {
    printf 'Pop Launcher did not focus its dedicated tab.\n' >&2
    exit 1
}
grep -Fq -- 'env LAUNCHER_MODE=popup' "$KITTY_TEST_LOG" || {
    printf 'Pop Launcher was not started in popup mode.\n' >&2
    exit 1
}
[[ "$(cat "$state_file")" == "popup 1" ]]

: >"$KITTY_TEST_LOG"
bash "$LAUNCHER_HOME/bin/launcherctl" popup
grep -Fq -- 'launch --type=tab --tab-title=Launcher' "$KITTY_TEST_LOG" || {
    printf 'Super+Space did not switch from Pop Launcher to the main Launcher.\n' >&2
    exit 1
}
grep -Fq -- '--action=show' "$KITTY_TEST_LOG" || {
    printf 'Main Launcher was not shown after switching from Pop Launcher.\n' >&2
    exit 1
}
if grep -Fq -- '--action=hide' "$KITTY_TEST_LOG"; then
    printf 'Switching back to the main Launcher hid the Kitty window.\n' >&2
    exit 1
fi
[[ "$(cat "$state_file")" == "apps 1" ]]

printf 'PASS Pop Launcher switches back to the main Launcher instead of hiding\n'

# Sessions is a third persistent tab in the same managed Kitty window.
: >"$KITTY_TEST_LOG"
printf 'sessions 0\\n' >"$state_file"
cat >"$KITTY_TEST_TABS" <<'JSON'
[{"id":1,"tabs":[{"id":1,"title":"Launcher","windows":[]},{"id":2,"title":"Pop Launcher","windows":[]},{"id":3,"title":"Sessions","windows":[]}]}]
JSON
bash "$LAUNCHER_HOME/bin/launcherctl" sessions

grep -Fq -- 'launch --type=tab --tab-title=Sessions' "$KITTY_TEST_LOG" || {
    printf 'Sessions did not open its dedicated tab.\\n' >&2
    exit 1
}
grep -Fq -- "$LAUNCHER_HOME/bin/sessions" "$KITTY_TEST_LOG" || {
    printf 'Sessions tab did not launch the Sessions menu.\\n' >&2
    exit 1
}
[[ "$(cat "$state_file")" == "sessions 1" ]]

: >"$KITTY_TEST_LOG"
bash "$LAUNCHER_HOME/bin/launcherctl" sessions
grep -Fq -- '--action=hide' "$KITTY_TEST_LOG" || {
    printf 'Toggling visible Sessions did not hide the shared window.\\n' >&2
    exit 1
}
[[ "$(cat "$state_file")" == "sessions 0" ]]

printf 'PASS Sessions opens and toggles in the shared Kitty window\\n'

