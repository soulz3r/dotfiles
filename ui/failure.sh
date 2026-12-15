#!/usr/bin/env bash
UI_FAILURE_CHOICE=""
ui_failure_prompt() {
	local stage="$1" log_path="$2"
	ui_header "Failed" >/dev/tty
	printf '\nStage %s failed.\nFull log: %s\n\n  1 Retry failed step\n  2 Skip this step and continue\n  3 Show last 30 log lines\n  4 Open log in pager\n  5 Abort\n\n  > ' "$stage" "$log_path" >/dev/tty
	IFS= read -r UI_FAILURE_CHOICE </dev/tty || UI_FAILURE_CHOICE=5
}
