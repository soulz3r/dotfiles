#!/usr/bin/env bash
ui_confirm() {
	local prompt="$1" default="${2:-yes}" answer previous_mode="$UI_MODE"
	ui_transition CONFIRM || return 1
	if ((UI_YES)); then
		if [[ "$default" == yes ]]; then UI_CONFIRM_RESULT=1; else UI_CONFIRM_RESULT=0; fi
	elif ((!UI_INTERACTIVE)); then
		UI_CONFIRM_RESULT=0
	else
		while :; do
			if [[ "$default" == yes ]]; then
				printf '%s [Y/n]: ' "$prompt" >/dev/tty
			else
				printf '%s [y/N]: ' "$prompt" >/dev/tty
			fi
			if ! IFS= read -r answer </dev/tty; then
				UI_CONFIRM_RESULT=0
				break
			fi
			case "${answer,,}" in
				y|yes) UI_CONFIRM_RESULT=1; break;;
				n|no) UI_CONFIRM_RESULT=0; break;;
				'')
					if [[ "$default" == yes ]]; then UI_CONFIRM_RESULT=1; else UI_CONFIRM_RESULT=0; fi
					break;;
				"$UI_ESCAPE"|q|Q) UI_CONFIRM_RESULT=0; break;;
				*) printf 'Please answer y or n.\n' >/dev/tty;;
			esac
		done
	fi
	if [[ "$previous_mode" == RUNNING ]]; then ui_transition RUNNING || return 1; fi
	((UI_CONFIRM_RESULT))
}
