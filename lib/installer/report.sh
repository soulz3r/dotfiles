#!/usr/bin/env bash

prepare_run_log() {
	local state_home="${XDG_STATE_HOME:-$HOME/.local/state}" log_dir stamp
	[[ "$state_home" == /* ]] || state_home="$HOME/.local/state"
	log_dir="$state_home/dotfiles/logs"
	mkdir -p -- "$log_dir" 2>/dev/null || { INSTALL_RUN_LOG=""; ui_error "Could not create persistent log directory: $log_dir"; return 1; }
	log_dir="$(cd -- "$log_dir" && pwd -P)" || { INSTALL_RUN_LOG=""; ui_error "Could not resolve the persistent log directory"; return 1; }
	stamp="$(date '+%Y-%m-%dT%H-%M-%S')"
	INSTALL_RUN_LOG="$log_dir/install-$stamp-$$.log"
	{
		printf 'dotfiles installer run\nPlatform: %s\nProfile: %s\nStarted: %s\n' "$PLATFORM" "${INSTALL_PROFILE:-desktop}" "$(date)"
	} >"$INSTALL_RUN_LOG" || { INSTALL_RUN_LOG=""; ui_error "Could not write the installer log"; return 1; }
}

package_installed_count() {
	local package count=0
	case "$PLATFORM" in
		freebsd) for package in "${FREEBSD_PACKAGES[@]}"; do pkg info -e "$package" >/dev/null 2>&1 && count=$((count+1)); done;;
		arch) for package in "${ARCH_PACKAGES[@]}" "${AUR_PACKAGES[@]}"; do pacman -Q "$package" >/dev/null 2>&1 && count=$((count+1)); done;;
		termux) for package in "${TERMUX_PACKAGES[@]}"; do dpkg-query -W -f='${Status}' "$package" 2>/dev/null | grep -q 'install ok installed' && count=$((count+1)); done;;
	esac
	printf '%s' "$count"
}


# Print three Termux package counts: current, upgradeable, and missing.
# apt-cache policy compares installed versions with repository candidates.
termux_package_plan_counts() {
	local package status installed candidate policy
	local current=0 updates=0 missing=0
	for package in "${TERMUX_PACKAGES[@]}"; do
		status="$(dpkg-query -W -f='${Status}' "$package" 2>/dev/null || true)"
		if [[ "$status" != "install ok installed" ]]; then
			missing=$((missing+1))
			continue
		fi
		policy="$(apt-cache policy "$package" 2>/dev/null || true)"
		installed="$(awk '/^[[:space:]]*Installed:/ {print $2; exit}' <<< "$policy")"
		candidate="$(awk '/^[[:space:]]*Candidate:/ {print $2; exit}' <<< "$policy")"
		if [[ -n "$candidate" && "$candidate" != "(none)" && -n "$installed" ]] && dpkg --compare-versions "$candidate" gt "$installed"; then
			updates=$((updates+1))
		else
			current=$((current+1))
		fi
	done
	printf '%s %s %s' "$current" "$updates" "$missing"
}
