#!/usr/bin/env bash

installer_signal_exit() {
	local signal="$1" status="$2"
	trap - INT TERM HUP QUIT
	INSTALL_CANCELLED=1
	printf '\nInterrupted by %s.\n' "$signal" >&2
	ui_shutdown
	[[ -z "${INSTALL_RUN_LOG:-}" ]] || printf 'Log: %s\n' "$INSTALL_RUN_LOG" >&2
	exit "$status"
}

installer_print_report() {
	local status="$1"
	if [[ -n "${INSTALL_RUN_LOG:-}" ]]; then
		ui_summary "$status" | tee -a "$INSTALL_RUN_LOG"
	else
		ui_summary "$status"
	fi
}

installer_ui_stage_plan() {
	local -a names=("$@")
	local optional
	for optional in "${INSTALL_OPTIONAL[@]}"; do
		case "$optional" in
			--deja) names+=("Optional Deja source build");;
			--cliamp)
				if [[ "$PLATFORM" == freebsd ]]; then names+=("Optional CLIAMP source build"); else names+=("Optional CLIAMP AUR install"); fi
				;;
			--fonts)
				if [[ "$PLATFORM" == freebsd ]]; then names+=("Optional Maple Mono font"); else names+=("Optional font package"); fi
				;;
			--yt-dlp) names+=("Optional managed yt-dlp environment");;
			--gpp0-wakeup) names+=("Optional GPP0 wakeup workaround");;
		esac
	done
	INSTALL_STAGE_TOTAL="${#names[@]}"
	ui_stage_plan "${names[@]}"
}

installer_run_selected() {
	local status=0 action
	case "$INSTALL_COMMAND" in
		full)
			installer_ui_stage_plan "Packages" "Configurations" "Neovim"
			run_stage "Packages" install_tools || status=$?
			if ((status==0)); then run_stage "Configurations" link || status=$?; fi
			if ((status==0)); then run_stage "Neovim plugin sync and verification" install_neovim_plugins || status=$?; fi
			;;
		packages)
			installer_ui_stage_plan "Packages"
			run_stage "Packages" install_tools || status=$?
			;;
		link)
			installer_ui_stage_plan "Configurations"
			run_stage "Configurations" link || status=$?
			;;
		repair)
			installer_ui_stage_plan "Configurations" "Neovim"
			run_stage "Configurations" link || status=$?
			if ((status==0)); then run_stage "Neovim plugin sync and verification" install_neovim_plugins || status=$?; fi
			;;
		status)
			installer_ui_stage_plan "Diagnostics"
			run_stage "Installation status" check_installation || status=$?
			;;
		--deja)
			installer_ui_stage_plan "Deja source build"
			run_stage "Deja source build" install_deja || status=$?
			;;
		--cliamp)
			installer_ui_stage_plan "CLIAMP optional install"
			case "$PLATFORM" in
				freebsd) run_stage "CLIAMP source build" install_cliamp_freebsd || status=$?;;
				arch) run_stage "CLIAMP AUR install" install_arch_cliamp || status=$?;;
				*) ui_error "CLIAMP is not configured for $PLATFORM"; return 2;;
			esac
			;;
		--yt-dlp)
			[[ "$PLATFORM" == freebsd ]] || { ui_error "Managed yt-dlp is currently supported only on FreeBSD"; return 2; }
			installer_ui_stage_plan "Managed yt-dlp environment"
			run_stage "Managed yt-dlp environment" install_yt_dlp_freebsd || status=$?
			;;
		--gpp0-wakeup)
			[[ "$PLATFORM" == arch ]] || { ui_error "GPP0 wakeup workaround is supported only on Arch"; return 2; }
			installer_ui_stage_plan "GPP0 wakeup workaround"
			run_stage "GPP0 wakeup workaround" install_gpp0_wakeup_fix || status=$?
			;;
		--fonts)
			if [[ "$PLATFORM" == freebsd ]]; then
				installer_ui_stage_plan "Maple Mono font"
				run_stage "Maple Mono font" install_maple_font_freebsd || status=$?
			elif [[ "$PLATFORM" == arch ]]; then
				installer_ui_stage_plan "Optional font package"
				run_stage "Optional font package" install_arch_fonts || status=$?
			else ui_error "Optional font installation is not configured for $PLATFORM"; return 2; fi
			;;
		*) ui_error "Unsupported command: $INSTALL_COMMAND"; return 2;;
	esac
	return "$status"
}

installer_main() {
	local optional_action
	detect_platform
	if [[ -z "${INSTALL_COMPOSITOR:-}" ]]; then
		if [[ "$PLATFORM" == freebsd ]]; then INSTALL_COMPOSITOR=i3; else INSTALL_COMPOSITOR=hyprland; fi
	fi
	if [[ -z "${INSTALL_PROFILE:-}" ]]; then
		if [[ "$PLATFORM" == termux ]]; then INSTALL_PROFILE=terminal; else INSTALL_PROFILE=desktop; fi
	fi
	INSTALL_COMPLETED=() INSTALL_FAILED=() INSTALL_SKIPPED=() INSTALL_NEXT_STEPS=()
	INSTALL_LINKED_COUNT=0 INSTALL_ALREADY_LINKED_COUNT=0 INSTALL_LINK_SKIPPED_COUNT=0 INSTALL_PACKAGE_UPDATES=0
	INSTALL_STARTED=$SECONDS INSTALL_STAGE_INDEX=0 INSTALL_STAGE_TOTAL=0
	INSTALL_FAILURE_LOG="" INSTALL_RUN_LOG="" INSTALL_CANCELLED=0 UI_ASK_DECIDED=0 UI_ASK_APPROVED=0
	trap 'ui_shutdown' EXIT
	trap 'installer_signal_exit INT 130' INT
	trap 'installer_signal_exit TERM 143' TERM
	trap 'installer_signal_exit HUP 129' HUP
	trap 'installer_signal_exit QUIT 131' QUIT

	ui_init
	ui_begin "$PLATFORM"
	case "$PLATFORM" in arch|freebsd|termux) ;; windows) ui_error "Windows is detected but not supported. Run the installer on Arch Linux, FreeBSD, or Termux."; return 2;; *) ui_error "Could not identify a supported platform. Supported systems: Arch Linux, FreeBSD 15.x amd64, and Termux. Platform support is documented in PLATFORMS.md."; return 2;; esac
	if (($#==0)) && ((UI_INTERACTIVE)); then
		if ui_menu; then
			case "$UI_MENU_RESULT" in
				all) set -- full;;
				packages) set -- packages;;
				link) set -- link;;
				repair) set -- repair;;
				check) set -- status;;
				advanced-run)
					set -- full --profile "$UI_MENU_PROFILE"
					if [[ "$PLATFORM" == arch ]]; then set -- "$@" --compositor "$UI_MENU_COMPOSITOR"; fi
					case "$UI_MENU_OVERWRITE" in ask) set -- "$@" --ask;; force) set -- "$@" --force;; esac
					((UI_MENU_DRY_RUN)) && set -- "$@" --dry-run
					[[ -z "$UI_MENU_COMPONENT" ]] || set -- "$@" --component "$UI_MENU_COMPONENT"
					for optional_action in "${UI_MENU_OPTIONAL[@]}"; do set -- "$@" "$optional_action"; done
					;;
				preview) set -- full --dry-run;;
				deja) set -- --deja;;
				cliamp) set -- --cliamp;;
				fonts) set -- --fonts;;
				ytdlp) set -- --yt-dlp;;
				profile-terminal) INSTALL_PROFILE=terminal; set -- full --profile terminal;;
				profile-desktop) INSTALL_PROFILE=desktop; set -- full --profile desktop;;
				profile-minimal) INSTALL_PROFILE=minimal; set -- full --profile minimal;;
				force) set -- full --force;;
				component-shells) set -- link --component shells;;
				component-editors) set -- link --component editors;;
				component-desktop) set -- link --component desktop;;
				component-tools) set -- link --component tools;;
				compositor-i3) INSTALL_COMPOSITOR=i3; set -- full --compositor i3;;
				compositor-hyprland) INSTALL_COMPOSITOR=hyprland; set -- full --compositor hyprland;;
				*) INSTALL_CANCELLED=1; installer_print_report 0; return 0;;
			esac
			if ((UI_MENU_VERBOSE)); then set -- "$@" --verbose; fi
		else INSTALL_CANCELLED=1; installer_print_report 0; return 0; fi
	fi
	parse_installer_args "$@" || return $?
	[[ "$INSTALL_COMMAND" == help ]] && return 0
	# Re-read declarative manifests after CLI profile selection.
	source "$PROJECT_ROOT/utils/packages"
	[[ "$INSTALL_COMMAND" == status ]] && UI_VERBOSE=1
	if ((INSTALL_DRY_RUN)); then INSTALL_RUN_LOG=""; else prepare_run_log || return 1; fi
	if [[ "$INSTALL_COMMAND" == status ]]; then
		local result=0
		if installer_run_selected; then result=0; else result=$?; fi
		installer_print_report "$result"
		return "$result"
	fi

	# Capture the package baseline in the parent shell. The plan is piped to
	# tee when logging is enabled, so values assigned while rendering it would
	# otherwise be lost in Bash's pipeline subshell.
	if [[ "$INSTALL_COMMAND" == full || "$INSTALL_COMMAND" == packages ]]; then
		INSTALL_PACKAGE_ALREADY="$(package_installed_count)"
	fi
	ui_transition PLAN || return 1
	if [[ -n "$INSTALL_RUN_LOG" ]]; then ui_show_plan | tee -a "$INSTALL_RUN_LOG" || return 1
	else ui_show_plan || return 1; fi
	if ((INSTALL_DRY_RUN)); then
		installer_print_report 0
		return 0
	fi
	if ((!INSTALL_YES)); then
		if ((!UI_INTERACTIVE)); then
			ui_error "Non-interactive mode requires --yes before making changes. Re-run with --yes."
			installer_print_report 2
			return 2
		fi
		ui_confirm "Proceed with $INSTALL_COMMAND for $PLATFORM ($INSTALL_PROFILE)?" no || {
			INSTALL_CANCELLED=1
			installer_print_report 0
			return 0
		}
	fi

	local run_status=0
	if installer_run_selected; then run_status=0; else run_status=$?; fi
	if ((run_status==0)); then
		local optional_action
		for optional_action in "${INSTALL_OPTIONAL[@]}"; do
			case "$optional_action" in
				--deja) run_stage "Optional Deja source build" install_deja || run_status=$?;;
				--cliamp) if [[ "$PLATFORM" == freebsd ]]; then run_stage "Optional CLIAMP source build" install_cliamp_freebsd || run_status=$?; elif [[ "$PLATFORM" == arch ]]; then run_stage "Optional CLIAMP AUR install" install_arch_cliamp || run_status=$?; else ui_error "CLIAMP is not configured for $PLATFORM"; run_status=2; fi;;
				--yt-dlp) run_stage "Optional managed yt-dlp environment" install_yt_dlp_freebsd || run_status=$?;;
				--fonts) if [[ "$PLATFORM" == freebsd ]]; then run_stage "Optional Maple Mono font" install_maple_font_freebsd || run_status=$?; else run_stage "Optional font package" install_arch_fonts || run_status=$?; fi;;
				--gpp0-wakeup) run_stage "Optional GPP0 wakeup workaround" install_gpp0_wakeup_fix || run_status=$?;;
			esac
			((run_status==0)) || break
		done
	fi
		installer_print_report "$run_status"
	return "$run_status"
}
