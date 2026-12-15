#!/usr/bin/env bash
ui_confirm() {
	local prompt="$1" default="${2:-yes}" answer
	ui_transition CONFIRM || return 1
	if ((UI_YES)); then UI_CONFIRM_RESULT=1; return 0; fi
	if ((!UI_INTERACTIVE)); then UI_CONFIRM_RESULT=0; return 1; fi
	while :; do
		if [[ "$default" == yes ]]; then
			printf '%s [Y/n]: ' "$prompt" >/dev/tty
		else
			printf '%s [y/N]: ' "$prompt" >/dev/tty
		fi
		if ! IFS= read -r answer </dev/tty; then
			UI_CONFIRM_RESULT=0
			return 1
		fi
		case "${answer,,}" in
			y|yes) UI_CONFIRM_RESULT=1; return 0;;
			n|no) UI_CONFIRM_RESULT=0; return 1;;
			'')
				if [[ "$default" == yes ]]; then UI_CONFIRM_RESULT=1; return 0; fi
				UI_CONFIRM_RESULT=0; return 1;;
			) UI_CONFIRM_RESULT=0; return 1;;
			*) printf 'Please answer y or n.\n' >/dev/tty;;
		esac
	done
}
\e') UI_CONFIRM_RESULT=0; return 1;;
			*) printf 'Please answer y or n.\n' >/dev/tty;;
		esac
	done
}
