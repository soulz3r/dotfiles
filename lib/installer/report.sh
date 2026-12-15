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

print_install_plan() {
	local total=0 installed=0 targets=0
	ui_header "Plan"
	ui_heading "Actions"
	local overwrite_mode output_mode execution_mode
	if ((INSTALL_FORCE)); then overwrite_mode="Back up and replace"; elif ((INSTALL_ASK)); then overwrite_mode="Batch confirmation"; else overwrite_mode="Preserve unmanaged"; fi
	if ((INSTALL_VERBOSE)); then output_mode="Verbose"; elif ((INSTALL_QUIET)); then output_mode="Quiet"; else output_mode="Normal"; fi
	if ((INSTALL_DRY_RUN)); then execution_mode="Dry run"; elif ((INSTALL_YES)); then execution_mode="Approved (--yes)"; else execution_mode="Confirmation required"; fi
	ui_kv "Overwrite" "$overwrite_mode"
	ui_kv "Output" "$output_mode"
	ui_kv "Execution" "$execution_mode"
	if [[ "$PLATFORM" == arch && "${INSTALL_PROFILE:-desktop}" == desktop ]]; then ui_kv "Compositor" "${INSTALL_COMPOSITOR:-hyprland}"; fi
	case "$INSTALL_COMMAND" in
		full|packages)
			case "$PLATFORM" in
				freebsd) total="${#FREEBSD_PACKAGES[@]}";;
				arch) total=$(("${#ARCH_PACKAGES[@]}"+"${#AUR_PACKAGES[@]}"));;
				termux) total="${#TERMUX_PACKAGES[@]}";;
				*) ui_error "Unsupported platform: $PLATFORM"; return 1;;
			esac
			installed="$(package_installed_count)"
			INSTALL_PACKAGE_TOTAL="$total" INSTALL_PACKAGE_ALREADY="$installed"
			if [[ "$PLATFORM" == termux ]]; then
				local current updates missing
				read -r current updates missing <<< "$(termux_package_plan_counts)"
				((UI_QUIET)) || printf '  %s Packages       %s requested  ·  %s current  ·  %s need updates  ·  %s missing\n' "$UI_GLYPH_BULLET" "$total" "$current" "$updates" "$missing"
			else
				((UI_QUIET)) || printf '  %s Packages       %s requested  ·  %s already present  ·  %s missing\n' "$UI_GLYPH_BULLET" "$total" "$installed" "$((total-installed))"
			fi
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
				((UI_QUIET)) || printf '  %s Configurations %s component only (%s)\n' "$UI_GLYPH_BULLET" "$INSTALL_COMPONENT" "$INSTALL_PROFILE"
			else
				((UI_QUIET)) || printf '  %s Configurations %s managed targets (safe linking)\n' "$UI_GLYPH_BULLET" "$targets"
			fi
			;;
	esac
	case "$INSTALL_COMMAND" in
		full|repair) ((UI_QUIET)) || printf '  %s Neovim         Plugin sync + native extension verification\n' "$UI_GLYPH_BULLET";;
		--deja|--cliamp|--fonts|--yt-dlp|--gpp0-wakeup) ((UI_QUIET)) || printf '  %s Optional       %s\n' "$UI_GLYPH_BULLET" "$INSTALL_COMMAND";;
	esac
	if (("${#INSTALL_OPTIONAL[@]}">0)); then
		((UI_QUIET)) || printf '  %s Optional       %s\n' "$UI_GLYPH_BULLET" "${INSTALL_OPTIONAL[*]}"
	else
		case "$INSTALL_COMMAND" in full|packages|link|repair) ((UI_QUIET)) || printf '  %s Optional       none\n' "$UI_GLYPH_BULLET";; esac
	fi
	ui_heading "Notes"
	[[ -z "$INSTALL_RUN_LOG" ]] || ui_kv "Log" "$INSTALL_RUN_LOG"
	case "$INSTALL_COMMAND" in full|link|repair) ui_note "Unmanaged files are preserved by default; --force backs them up and replaces them, while --ask requests one approval for the replacement batch.";; esac
	case "$INSTALL_COMMAND" in full|packages) ui_note "Package installation may require administrator privileges.";; esac
	if [[ "$INSTALL_COMMAND" == full || "$INSTALL_COMMAND" == packages ]]; then
		case "$PLATFORM" in
			arch) ui_note "Arch runs pacman -Syu; installed system packages may be upgraded along with the selected packages.";;
			freebsd) ui_note "FreeBSD checks for updates to requested installed packages, then installs any missing packages.";;
			termux) ui_note "Termux runs pkg upgrade -y before installing missing packages. Update counts use local apt metadata until pkg update refreshes it.";;
		esac
	fi
	case "$INSTALL_COMMAND" in --deja|--cliamp|--fonts|--yt-dlp|--gpp0-wakeup) ui_note "This optional stage may download or compile additional software.";; esac
	if (("${#INSTALL_OPTIONAL[@]}">0)); then ui_note "Optional stages selected: ${INSTALL_OPTIONAL[*]}."; fi
	if [[ "$PLATFORM" == arch && ( "$INSTALL_COMMAND" == full || "$INSTALL_COMMAND" == packages ) ]] && (("${#AUR_PACKAGES[@]}">0)); then ui_note "AUR builds may take several minutes."; fi
	return 0
}

print_final_report() {
	local status="$1" item elapsed elapsed_minutes elapsed_seconds report_title package_current=0 package_new=0 package_updated=0
	if [[ "$INSTALL_COMMAND" == full || "$INSTALL_COMMAND" == packages ]]; then
		package_current="$(package_installed_count)"
		package_new=$((package_current-${INSTALL_PACKAGE_ALREADY:-0}))
		((package_new<0)) && package_new=0
		package_updated="${INSTALL_PACKAGE_UPDATES:-0}"
	fi
	elapsed=$((SECONDS-INSTALL_STARTED))
	elapsed_minutes=$((elapsed/60)) elapsed_seconds=$((elapsed%60))
	case "$INSTALL_COMMAND" in full) report_title="Full setup";; packages) report_title="Packages";; link) report_title="Configurations";; repair) report_title="Repair";; status) report_title="Status";; --deja) report_title="Deja";; --cliamp) report_title="CLIAMP";; --fonts) report_title="Fonts";; --yt-dlp) report_title="Managed yt-dlp";; --gpp0-wakeup) report_title="GPP0 workaround";; *) report_title="${INSTALL_COMMAND^}";; esac
	if ((INSTALL_CANCELLED)); then ui_header "Cancelled"
	elif ((status==0)); then ui_header "Completed"
	else ui_header "Failed"; fi
	if ((elapsed_minutes>0)); then
		printf '\n%s finished in %dm %02ds\n' "$report_title" "$elapsed_minutes" "$elapsed_seconds"
	else
		printf '\n%s finished in %ds\n' "$report_title" "$elapsed_seconds"
	fi
	if ((INSTALL_DRY_RUN)); then printf '\nDry run complete. No changes were made.\n'; fi
	printf '\nResults\n'
	if [[ "$INSTALL_COMMAND" == full || "$INSTALL_COMMAND" == packages ]]; then
		if [[ "$PLATFORM" == termux ]]; then
			local package_already_current=$((${INSTALL_PACKAGE_ALREADY:-0}-package_updated))
			((package_already_current<0)) && package_already_current=0
			printf '  Packages          %s newly installed, %s updated, %s already current\n' "$package_new" "$package_updated" "$package_already_current"
		else
			printf '  Packages          %s newly installed, %s present before run\n' "$package_new" "${INSTALL_PACKAGE_ALREADY:-0}"
		fi
	fi
	if [[ "$INSTALL_COMMAND" == full || "$INSTALL_COMMAND" == link || "$INSTALL_COMMAND" == repair ]] && ((!INSTALL_DRY_RUN)); then
		printf '  Configurations    %s linked, %s already linked, %s preserved\n' "${INSTALL_LINKED_COUNT:-0}" "${INSTALL_ALREADY_LINKED_COUNT:-0}" "${INSTALL_LINK_SKIPPED_COUNT:-0}"
	fi
	printf '  %s %s stage(s) completed\n' "$UI_GLYPH_DONE" "${#INSTALL_COMPLETED[@]}"
	printf '  %s %s stage(s) failed\n' "$UI_GLYPH_FAILED" "${#INSTALL_FAILED[@]}"
	printf '  %s %s stage(s) skipped\n' "$UI_GLYPH_PENDING" "${#INSTALL_SKIPPED[@]}"
	for item in "${INSTALL_COMPLETED[@]}"; do printf '  %s %s\n' "$UI_GLYPH_DONE" "$item"; done
	for item in "${INSTALL_SKIPPED[@]}"; do printf '  %s %s\n' "$UI_GLYPH_PENDING" "$item"; done
	for item in "${INSTALL_FAILED[@]}"; do printf '  %s %s\n' "$UI_GLYPH_FAILED" "$item"; done
	if ((status==0 && !INSTALL_CANCELLED)); then
		if (("${#INSTALL_SKIPPED[@]}">0)); then printf '\nCompleted with skipped steps.\n'; else printf '\nCompleted successfully.\n'; fi
	elif ((INSTALL_CANCELLED)); then
		printf '\nCancelled. Completed work was not rolled back.\n'
	else
		printf '\nFinished with errors. Resolve the failed stage(s), then run ./install repair.\n'
	fi
	if [[ -n "$INSTALL_RUN_LOG" ]]; then
		printf '\nLog saved to: %s\n' "$INSTALL_RUN_LOG"
	elif ((INSTALL_DRY_RUN)); then
		printf '\nNo log written (dry run).\n'
	else
		printf '\nPersistent log unavailable; output above is the only retained report.\n'
	fi
	local -a next_steps=()
	if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]] && [[ -d "$HOME/.local/bin" ]] && find "$HOME/.local/bin" -maxdepth 1 -type f -perm -111 -print -quit 2>/dev/null | grep -q .; then
		next_steps+=("Add $HOME/.local/bin to PATH.")
	fi
	if [[ -n "${INSTALL_FONT_INSTALLED:-}" ]]; then next_steps+=("Run fc-cache -f if the new font does not appear."); fi
	next_steps+=("${INSTALL_NEXT_STEPS[@]}")
	if (("${#next_steps[@]}">0)); then
		printf '\nNext steps\n'
		for item in "${next_steps[@]}"; do printf '  %s %s\n' "$UI_GLYPH_BULLET" "$item"; done
	fi
}
