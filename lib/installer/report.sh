#!/usr/bin/env bash

prepare_run_log() {
	local state_home="${XDG_STATE_HOME:-$HOME/.local/state}" log_dir
	[[ "$state_home" == /* ]] || state_home="$HOME/.local/state"
	log_dir="$state_home/dotfiles/logs"
	if mkdir -p -- "$log_dir" 2>/dev/null; then
		INSTALL_RUN_LOG="$(mktemp "$log_dir/install-$(date +%Y%m%d-%H%M%S).XXXXXX.log" 2>/dev/null || true)"
	fi
	if [[ -n "$INSTALL_RUN_LOG" ]]; then
		printf 'MINMAX / DOTFILES installer log\nPlatform: %s\nStarted: %s\n' "$PLATFORM" "$(date)" >"$INSTALL_RUN_LOG"
	fi
}

print_final_report() {
	local status="$1" item completed failed
	completed="${#INSTALL_COMPLETED[@]}"
	failed="${#INSTALL_FAILED[@]}"
	printf '\nMINMAX / DOTFILES  ·  FINAL REPORT\n'
	printf 'Platform: %s  ·  Elapsed: %ss\n' "$PLATFORM" "$((SECONDS-INSTALL_STARTED))"
	printf 'Stages: %s completed  ·  %s failed\n' "$completed" "$failed"
	if ((INSTALL_CANCELLED)); then printf 'Status: CANCELLED\n'; fi
	for item in "${INSTALL_COMPLETED[@]}"; do printf '  ├─ ✓ %s\n' "$item"; done
	for item in "${INSTALL_FAILED[@]}"; do printf '  ├─ ✗ %s\n' "$item"; done
	if (("${#UI_LOGS[@]}" > 0)); then
		printf '\nWarnings and errors (most recent first):\n'
		local log_index log_start
		log_start=$(("${#UI_LOGS[@]}"-12)); ((log_start<0)) && log_start=0
		for ((log_index=log_start;log_index<${#UI_LOGS[@]};log_index++)); do
			printf '  ├─ %s\n' "${UI_LOGS[log_index]}"
		done
	fi
	if ((status==0 && !INSTALL_CANCELLED)); then printf '  └─ ✓ Installer finished successfully\n'
	elif ((INSTALL_CANCELLED)); then printf '  └─ Installation cancelled\n'
	else printf '  └─ Installer finished with errors\n'; fi
	if [[ -n "$INSTALL_RUN_LOG" && -s "$INSTALL_RUN_LOG" ]]; then
		printf '\nRecent output (last 12 lines):\n'
		tail -n 12 "$INSTALL_RUN_LOG" | sed 's/^/  /'
		printf '\nFull log: %s\n' "$INSTALL_RUN_LOG"
	else
		printf '\nNo persistent run log could be created.\n'
	fi
}

print_install_report() {
	local item completed failed elapsed
	completed="${#INSTALL_COMPLETED[@]}"
	failed="${#INSTALL_FAILED[@]}"
	elapsed=$((SECONDS - INSTALL_STARTED))

	ui_heading "Run summary"
	ui_kv "Platform" "$PLATFORM"
	ui_kv "Completed" "$completed stage(s)"
	ui_kv "Failed" "$failed stage(s)"
	ui_kv "Elapsed" "${elapsed}s"

	if ((completed > 0)); then
		for item in "${INSTALL_COMPLETED[@]}"; do ui_success "$item"; done
	fi

	if ((INSTALL_CANCELLED)); then
		ui_info "Installation cancelled by user; no system changes were made."
		return 0
	fi

	if ((failed > 0)); then
		ui_divider
		ui_error "Needs attention"
		for item in "${INSTALL_FAILED[@]}"; do ui_error "$item"; done
		ui_info "Re-run ./install --repair after resolving the reported errors."
		[[ -z "$INSTALL_FAILURE_LOG" ]] || ui_info "Full failure log: $INSTALL_FAILURE_LOG"
		return 1
	fi

	ui_success "All requested stages completed"
	return 0
}
