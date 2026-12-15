#!/usr/bin/env bash
ui_header() {
	local title="${1:-dotfiles}" width platform_label rule
	((UI_QUIET)) && return 0
	ui_refresh_size
	case "$UI_PLATFORM" in
		arch) platform_label="Arch Linux";;
		freebsd) platform_label="FreeBSD";;
		termux) platform_label="Termux";;
		windows) platform_label="Windows";;
		*) platform_label="$UI_PLATFORM";;
	esac
	printf '\n%s\n' "$title"
	printf '  Platform  %s    Profile  %s\n' "$platform_label" "${INSTALL_PROFILE:-desktop}"
	if [[ "$UI_PLATFORM" == arch && "${INSTALL_PROFILE:-desktop}" == desktop ]]; then
		printf '  Compositor  %s\n' "${INSTALL_COMPOSITOR:-hyprland}"
	fi
	width="$UI_COLUMNS"
	((width>60)) && width=60
	printf -v rule '%*s' "$width" ''
	printf '%s\n' "${rule// /-}"
}
