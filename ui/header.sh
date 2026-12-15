#!/usr/bin/env bash
ui_header() {
	local title="${1:-dotfiles}" width
	((UI_QUIET)) && return 0
	ui_refresh_size
	printf '\n%s\n' "$title"
	printf '  Platform  %s    Profile  %s\n' "$UI_PLATFORM" "${INSTALL_PROFILE:-desktop}"
	printf '%s\n' '------------------------------------------------------------'
}
