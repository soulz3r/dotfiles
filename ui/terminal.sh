#!/usr/bin/env bash
ui_init() {
	UI_INTERACTIVE=0
	[[ -t 0 && -t 1 && "${TERM:-dumb}" != dumb ]] && UI_INTERACTIVE=1
	ui_refresh_size
}
ui_refresh_size() {
	local size
	UI_COLUMNS="${COLUMNS:-80}" UI_LINES="${LINES:-24}"
	if ((UI_INTERACTIVE)); then
		size="$(stty size </dev/tty 2>/dev/null || true)"
		if [[ "$size" =~ ^[0-9]+[[:space:]]+([0-9]+)$ ]]; then UI_COLUMNS="${BASH_REMATCH[1]}"; fi
	fi
	[[ "$UI_COLUMNS" =~ ^[0-9]+$ ]] || UI_COLUMNS=80
	((UI_COLUMNS<20)) && UI_COLUMNS=20
	return 0
}
# The line-oriented renderer never changes termios, cursor visibility, or screen buffers.
ui_shutdown() { :; }
