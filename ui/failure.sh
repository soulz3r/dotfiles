#!/usr/bin/env bash
UI_FAILURE_CHOICE=""
ui_failure_prompt() {
	local stage="$1" log_path="$2"
	((UI_INTERACTIVE)) || return 1
	[[ "$UI_MODE" == FAILED ]] || ui_transition FAILED || return 1
	while :; do
	ui_header "Failed" >/dev/tty
		printf '\nStage %s failed.\nFull log: %s\n\n  1 Retry failed step\n  2 Skip this step and continue\n  3 Show last 30 log lines\n  4 Open log in pager\n  5 Abort\n\n  > ' "$stage" "$log_path" >/dev/tty
		IFS= read -r UI_FAILURE_CHOICE </dev/tty || UI_FAILURE_CHOICE=5
		case "$UI_FAILURE_CHOICE" in
			1|2|3|4|5) return 0;;
			"$UI_ESCAPE") UI_FAILURE_CHOICE=5; return 0;;
			q|Q) UI_FAILURE_CHOICE=5; return 0;;
			*) printf 'Choose 1-5, or press Escape to abort.\n' >/dev/tty;;
		esac
	done
}
