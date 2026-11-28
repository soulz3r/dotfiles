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

cat >"$mock_bin/hyprlock" <<'MOCK'
#!/usr/bin/env bash
printf 'hyprlock\n' >>"$SESSION_LOG"
: >"$HYPRLOCK_READY"
printf '%s\n' "$$" >"$HYPRLOCK_PID_FILE"
sleep 30
MOCK

cat >"$mock_bin/hyprctl" <<'MOCK'
#!/usr/bin/env bash
if [[ "$1" == -j && "$2" == layers ]]; then
	if [[ -e "$HYPRLOCK_READY" ]]; then
		printf '{"monitors":[{"levels":[[{"namespace":"hyprlock"}]]}]}\n'
	else
		printf '{"monitors":[{"levels":[]}]}\n'
	fi
	exit 0
fi
printf 'hyprctl %s\n' "$*" >>"$SESSION_LOG"
MOCK

cat >"$mock_bin/uwsm" <<'MOCK'
#!/usr/bin/env bash
if [[ "$1" == check && "$2" == is-active ]]; then
	[[ -e "$UWSM_ACTIVE" ]]
	exit $?
fi
printf 'uwsm %s\\n' "$*" >>"$SESSION_LOG"
MOCK

cat >"$mock_bin/systemctl" <<'MOCK'
#!/usr/bin/env bash
if [[ "$1" == --user && "$2" == list-units ]]; then
	if [[ -e "$UWSM_ACTIVE" ]]; then
		printf 'wayland-wm@hyprland.service loaded active running Hyprland\n'
	fi
	exit 0
fi
printf 'systemctl %s\n' "$*" >>"$SESSION_LOG"
if [[ "$1" == suspend && -r "$HYPRLOCK_PID_FILE" ]]; then
	read -r lock_pid <"$HYPRLOCK_PID_FILE"
	kill "$lock_pid" 2>/dev/null || true
fi
MOCK

chmod +x "$mock_bin/"*

export PATH="$mock_bin:$PATH"
export XDG_RUNTIME_DIR="$runtime_dir"
export SESSION_LOG="$temporary_dir/actions"
export FZF_CALL_COUNT="$temporary_dir/fzf-count"
export FZF_CONFIRM=cancel
export HYPRLOCK_READY="$temporary_dir/hyprlock-ready"
export HYPRLOCK_PID_FILE="$temporary_dir/hyprlock.pid"
export UWSM_ACTIVE="$temporary_dir/uwsm-active"
export UWSM_ACTIVE="$temporary_dir/uwsm-active"
: >"$SESSION_LOG"

run_action() {
	rm -f -- "$FZF_CALL_COUNT" "$HYPRLOCK_READY"
	FZF_ACTION="$1" FZF_CONFIRM="${2:-cancel}" \
		bash "$LAUNCHER_HOME/bin/sessions"
}

# Suspend waits for the actual Hyprlock layer before calling systemctl.
run_action suspend
grep -Fq -- 'hyprlock' "$SESSION_LOG"
grep -Fq -- 'systemctl suspend' "$SESSION_LOG"
[[ "$(cat "$runtime_dir/launcher/session.state")" == 'sessions 0' ]]

# Exit locks first, then waits for the lock surface to disappear after unlock.
# It must not depend on the hyprlock process exiting.
cat >"$mock_bin/hyprlock" <<'MOCK'
#!/usr/bin/env bash
printf 'hyprlock\n' >>"$SESSION_LOG"
: >"$HYPRLOCK_READY"
sleep 0.3
rm -f "$HYPRLOCK_READY"
MOCK
: >"$SESSION_LOG"
run_action exit
grep -Fq -- 'hyprlock' "$SESSION_LOG"
grep -Fq -- "hyprctl dispatch hl.dsp.exit()" "$SESSION_LOG"
[[ "$(cat "$runtime_dir/launcher/session.state")" == 'sessions 0' ]]

# UWSM-managed sessions use the session manager's graceful shutdown.
: >"$SESSION_LOG"
: >"$UWSM_ACTIVE"
run_action exit
grep -Fq -- 'uwsm stop' "$SESSION_LOG"
! grep -Fq -- 'hyprctl dispatch exit' "$SESSION_LOG"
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
