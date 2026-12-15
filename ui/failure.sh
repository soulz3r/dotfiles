#!/usr/bin/env bash
UI_FAILURE_CHOICE=""
ui_failure_prompt() {
	local stage="$1" log_path="$2" exit_status="${3:-unknown}"
	((UI_INTERACTIVE)) || return 1
	[[ "$UI_MODE" == FAILED ]] || ui_transition FAILED || return 1
	while :; do
	ui_header "Failed" >/dev/tty
		printf '\nThe following item failed:\n\n  %s %s (exit status %s)\n\nFull log\n  %s\n\nWhat do you want to do?\n\n  1 Retry failed steps\n  2 Skip failed steps and continue\n  3 Show last 30 lines of log\n  4 Open log in pager\n  5 Abort\n\n  > ' "$UI_GLYPH_BULLET" "$stage" "$exit_status" "$log_path" >/dev/tty
		IFS= read -r UI_FAILURE_CHOICE </dev/tty || UI_FAILURE_CHOICE=5
		case "$UI_FAILURE_CHOICE" in
			1|2|3|4|5) return 0;;
			"$UI_ESCAPE") UI_FAILURE_CHOICE=5; return 0;;
			q|Q) UI_FAILURE_CHOICE=5; return 0;;
			*) printf 'Choose 1-5, or press Escape to abort.\n' >/dev/tty;;
		esac
	done
}
