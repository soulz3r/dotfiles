#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
temporary_dir="$(mktemp -d)"
trap 'rm -rf -- "$temporary_dir"' EXIT

mock_bin="$temporary_dir/bin"
runtime_dir="$temporary_dir/runtime"
mkdir -p "$mock_bin" "$runtime_dir"

cat >"$mock_bin/fzf" <<'MOCK'
#!/usr/bin/env bash
count=0
[[ ! -f "$FZF_CALL_COUNT" ]] || read -r count <"$FZF_CALL_COUNT"
count=$((count + 1))
printf '%s\n' "$count" >"$FZF_CALL_COUNT"
if [[ "$*" == *"Confirm "* ]]; then
	printf '%s\n' "$FZF_CONFIRM"
elif ((count > 2)); then
	exit 1
else
	printf '%s\n' "$FZF_ACTION"
fi
MOCK

cat >"$mock_bin/kitten" <<'MOCK'
#!/usr/bin/env bash
printf 'kitten %s\n' "$*" >>"$SESSION_LOG"
MOCK

cat >"$mock_bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
printf 'hyprctl %s\\n' "$*" >>"$SESSION_LOG"
MOCK

cat >"$mock_bin/hyprshutdown" <<'MOCK'
#!/usr/bin/env bash
printf 'hyprshutdown\\n' >>"$SESSION_LOG"
MOCK
cat >"$mock_bin/uwsm" <<'MOCK'
#!/usr/bin/env bash
if [[ "$1" == check && "$2" == is-active && "$3" == hyprland ]]; then
	[[ -e "$UWSM_ACTIVE" ]]
	exit $?
fi
printf 'uwsm %s\\n' "$*" >>"$SESSION_LOG"
MOCK
cat >"$mock_bin/systemctl" <<'MOCK'
#!/usr/bin/env bash
printf 'systemctl %s\\n' "$*" >>"$SESSION_LOG"
MOCK
chmod +x "$mock_bin/"*

export PATH="$mock_bin:$PATH"
export XDG_RUNTIME_DIR="$runtime_dir"
export SESSION_LOG="$temporary_dir/actions"
export FZF_CALL_COUNT="$temporary_dir/fzf-count"
export FZF_CONFIRM=cancel
export UWSM_ACTIVE="$temporary_dir/uwsm-active"
: >"$SESSION_LOG"

run_action() {
	rm -f -- "$FZF_CALL_COUNT"
	FZF_ACTION="$1" FZF_CONFIRM="${2:-cancel}" \
		bash "$LAUNCHER_HOME/bin/sessions"
}

# Suspend is delegated directly to systemd.
run_action suspend
grep -Fq -- 'systemctl suspend' "$SESSION_LOG"
! grep -Fq -- 'hyprlock' "$SESSION_LOG"
[[ "$(cat "$runtime_dir/launcher/session.state")" == 'sessions 0' ]]

# A normal Hyprland session uses hyprshutdown for graceful application shutdown.
: >"$SESSION_LOG"
run_action exit
grep -Fq -- 'hyprshutdown' "$SESSION_LOG"
! grep -Fq -- 'uwsm stop' "$SESSION_LOG"
[[ "$(cat "$runtime_dir/launcher/session.state")" == 'sessions 0' ]]

# UWSM-managed sessions must use UWSM's ordered shutdown.
: >"$SESSION_LOG"
: >"$UWSM_ACTIVE"
run_action exit
grep -Fq -- 'uwsm stop' "$SESSION_LOG"
! grep -Fq -- 'hyprshutdown' "$SESSION_LOG"
rm -f "$UWSM_ACTIVE"

# Destructive actions are cancelled unless the second fzf prompt confirms.
: >"$SESSION_LOG"
run_action shutdown cancel
! grep -Fq -- 'systemctl poweroff' "$SESSION_LOG"
! grep -Fq -- 'kitten ' "$SESSION_LOG"

: >"$SESSION_LOG"
run_action reboot confirm
grep -Fq -- 'systemctl reboot' "$SESSION_LOG"

: >"$SESSION_LOG"
run_action shutdown confirm
grep -Fq -- 'systemctl poweroff' "$SESSION_LOG"

printf 'PASS Sessions menu actions and destructive-action confirmation\n'
