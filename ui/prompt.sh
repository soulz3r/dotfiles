#!/usr/bin/env bash
ui_confirm() {
	local prompt="$1" default="${2:-yes}" answer
	if ((UI_YES)) && [[ "$default" == yes ]]; then UI_CONFIRM_RESULT=1; return 0; fi
	if ((!UI_INTERACTIVE)); then UI_CONFIRM_RESULT=0; return 1; fi
	if [[ "$default" == yes ]]; then
		printf '%s [Y/n]: ' "$prompt" >/dev/tty
		IFS= read -r answer </dev/tty || answer=""
		case "${answer,,}" in n|no) UI_CONFIRM_RESULT=0;; *) UI_CONFIRM_RESULT=1;; esac
	else
		printf '%s [y/N]: ' "$prompt" >/dev/tty
		IFS= read -r answer </dev/tty || answer=""
		case "${answer,,}" in y|yes) UI_CONFIRM_RESULT=1;; *) UI_CONFIRM_RESULT=0;; esac
	fi
	((UI_CONFIRM_RESULT))
}
