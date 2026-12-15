#!/usr/bin/env bash

prepare_run_log() {
	local state_home="${XDG_STATE_HOME:-$HOME/.local/state}" log_dir stamp
	[[ "$state_home" == /* ]] || state_home="$HOME/.local/state"
	log_dir="$state_home/dotfiles/logs"
	mkdir -p -- "$log_dir" 2>/dev/null || { INSTALL_RUN_LOG=""; ui_warn "Could not create persistent log directory: $log_dir"; return 0; }
	stamp="$(date '+%Y-%m-%dT%H-%M-%S')"
	INSTALL_RUN_LOG="$log_dir/install-$stamp-$$.log"
	{
		printf 'dotfiles installer run\nPlatform: %s\nProfile: %s\nStarted: %s\n' "$PLATFORM" "${INSTALL_PROFILE:-desktop}" "$(date)"
	} >"$INSTALL_RUN_LOG" || { INSTALL_RUN_LOG=""; ui_warn "Could not write the installer log"; }
}

print_install_plan() {
	ui_heading "Plan"
	ui_kv "Platform" "$PLATFORM"
	ui_kv "Profile" "${INSTALL_PROFILE:-desktop}"
	case "$PLATFORM" in
		freebsd) ui_kv "Packages" "${#FREEBSD_PACKAGES[@]} requested";;
		arch) ui_kv "Packages" "${#ARCH_PACKAGES[@]} official + ${#AUR_PACKAGES[@]} AUR";;
		termux) ui_kv "Packages" "${#TERMUX_PACKAGES[@]} requested";;
		*) ui_error "Unsupported platform: $PLATFORM"; return 1;;
	esac
	ui_step "Packages and required platform tools"
	ui_step "Managed configuration links"
	ui_step "Neovim plugin synchronization and verification"
	ui_info "Source builds are optional and are not included in the base setup."
	ui_info "Administrator privileges may be required for package installation."
	ui_info "No changes have been made."
}

print_final_report() {
	local status="$1" item elapsed
	elapsed=$((SECONDS-INSTALL_STARTED))
	printf '\nResults\n'
	printf '  ✓ %s stage(s) completed\n' "${#INSTALL_COMPLETED[@]}"
	printf '  ✗ %s stage(s) failed\n' "${#INSTALL_FAILED[@]}"
	printf '  – %s stage(s) skipped\n' "${#INSTALL_SKIPPED[@]}"
	printf '  Elapsed  %ss\n' "$elapsed"
	for item in "${INSTALL_COMPLETED[@]}"; do printf '  ✓ %s\n' "$item"; done
	for item in "${INSTALL_SKIPPED[@]}"; do printf '  – %s\n' "$item"; done
	for item in "${INSTALL_FAILED[@]}"; do printf '  ✗ %s\n' "$item"; done
	if ((status==0 && !INSTALL_CANCELLED)); then
		printf '\nCompleted successfully.\n'
	elif ((INSTALL_CANCELLED)); then
		printf '\nCancelled. Completed work was not rolled back.\n'
	else
		printf '\nFinished with errors. Resolve the failed stage(s), then run ./install repair.\n'
	fi
	if [[ -n "$INSTALL_RUN_LOG" ]]; then
		printf '\nFull log: %s\n' "$INSTALL_RUN_LOG"
		printf '\nRecent log entries:\n'
		tail -n 12 "$INSTALL_RUN_LOG" | sed 's/^/  /'
	else
		printf '\nPersistent log unavailable; output above is the only retained report.\n'
	fi
	if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]] && [[ -d "$HOME/.local/bin" ]]; then
		printf '\nNext step: add %s to PATH.\n' "$HOME/.local/bin"
	fi
	if [[ -n "${INSTALL_FONT_INSTALLED:-}" ]]; then printf '\nNext step: run fc-cache -f if fonts do not appear.\n'; fi
}
