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

package_installed_count() {
	local package count=0
	case "$PLATFORM" in
		freebsd) for package in "${FREEBSD_PACKAGES[@]}"; do pkg info -e "$package" >/dev/null 2>&1 && count=$((count+1)); done;;
		arch) for package in "${ARCH_PACKAGES[@]}" "${AUR_PACKAGES[@]}"; do pacman -Q "$package" >/dev/null 2>&1 && count=$((count+1)); done;;
		termux) for package in "${TERMUX_PACKAGES[@]}"; do dpkg-query -W -f='${Status}' "$package" 2>/dev/null | grep -q 'install ok installed' && count=$((count+1)); done;;
	esac
	printf '%s' "$count"
}

print_install_plan() {
	local total=0 installed=0 targets=0
	ui_heading "Plan"
	ui_kv "Platform" "$PLATFORM"
	ui_kv "Profile" "${INSTALL_PROFILE:-desktop}"
	case "$INSTALL_COMMAND" in
		full|packages)
			case "$PLATFORM" in
				freebsd) total="${#FREEBSD_PACKAGES[@]}";;
				arch) total=$(("${#ARCH_PACKAGES[@]}"+"${#AUR_PACKAGES[@]}"));;
				termux) total="${#TERMUX_PACKAGES[@]}";;
				*) ui_error "Unsupported platform: $PLATFORM"; return 1;;
			esac
			installed="$(package_installed_count)"
			printf '  ${UI_GLYPH_BULLET} Packages       %s requested  ·  %s already present  ·  %s to install\n' "$total" "$installed" "$((total-installed))"
			;;
	esac
	case "$INSTALL_COMMAND" in
		full|link|repair)
			case "$PLATFORM" in
				freebsd) targets="${#FREEBSD_DOTS[@]}";;
				arch) targets="${#ARCH_DOTS[@]}";;
				termux) targets="${#TERMUX_DOTS[@]}";;
			esac
			if [[ -n "${INSTALL_COMPONENT:-}" ]]; then
				printf '  ${UI_GLYPH_BULLET} Configurations %s component only (%s)\n' "$INSTALL_COMPONENT" "$INSTALL_PROFILE"
			else
				printf '  ${UI_GLYPH_BULLET} Configurations %s managed targets (safe linking)\n' "$targets"
			fi
			;;
	esac
	case "$INSTALL_COMMAND" in
		full|repair) printf '  ${UI_GLYPH_BULLET} Neovim         Plugin sync + native extension verification\n';;
		--deja|--cliamp|--fonts|--yt-dlp) printf '  ${UI_GLYPH_BULLET} Optional       %s\n' "$INSTALL_COMMAND";;
	esac
	if (("${#INSTALL_OPTIONAL[@]}">0)); then
		printf '  ${UI_GLYPH_BULLET} Optional       %s\n' "${INSTALL_OPTIONAL[*]}"
	else
		case "$INSTALL_COMMAND" in full|packages|link|repair) printf '  ${UI_GLYPH_BULLET} Optional       none\n';; esac
	fi
	ui_heading "Notes"
	ui_info "Some package steps require administrator privileges."
	ui_info "Source builds are separate optional stages."
}

print_final_report() {
	local status="$1" item elapsed
	elapsed=$((SECONDS-INSTALL_STARTED))
	printf '\nResults\n'
	printf '  ${UI_GLYPH_DONE} %s stage(s) completed\n' "${#INSTALL_COMPLETED[@]}"
	printf '  ${UI_GLYPH_FAILED} %s stage(s) failed\n' "${#INSTALL_FAILED[@]}"
	printf '  ${UI_GLYPH_PENDING} %s stage(s) skipped\n' "${#INSTALL_SKIPPED[@]}"
	printf '  Elapsed  %ss\n' "$elapsed"
	for item in "${INSTALL_COMPLETED[@]}"; do printf '  ${UI_GLYPH_DONE} %s\n' "$item"; done
	for item in "${INSTALL_SKIPPED[@]}"; do printf '  ${UI_GLYPH_PENDING} %s\n' "$item"; done
	for item in "${INSTALL_FAILED[@]}"; do printf '  ${UI_GLYPH_FAILED} %s\n' "$item"; done
	if ((status==0 && !INSTALL_CANCELLED)); then
		if (("${#INSTALL_SKIPPED[@]}">0)); then printf '\nCompleted with skipped steps.\n'; else printf '\nCompleted successfully.\n'; fi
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
	if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]] && [[ -d "$HOME/.local/bin" ]] && find "$HOME/.local/bin" -maxdepth 1 -type f -perm -111 -print -quit 2>/dev/null | grep -q .; then
		printf '\nNext step: add %s to PATH.\n' "$HOME/.local/bin"
	fi
	if [[ -n "${INSTALL_FONT_INSTALLED:-}" ]]; then printf '\nNext step: run fc-cache -f if fonts do not appear.\n'; fi
	for item in "${INSTALL_NEXT_STEPS[@]}"; do printf '\nNext step: %s\n' "$item"; done
}
