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

installer_run_selected() {
	local status=0 action
	case "$INSTALL_COMMAND" in
		full)
			INSTALL_STAGE_TOTAL=3
			ui_stage_plan "Packages" "Configurations" "Neovim"
			run_stage "Packages" install_tools || status=$?
			if ((status==0)); then run_stage "Configurations" link || status=$?; fi
			if ((status==0)); then run_stage "Neovim plugin sync and verification" install_neovim_plugins || status=$?; fi
			;;
		packages)
			INSTALL_STAGE_TOTAL=1; ui_stage_plan "Packages"
			run_stage "Packages" install_tools || status=$?
			;;
		link)
			INSTALL_STAGE_TOTAL=1; ui_stage_plan "Configurations"
			run_stage "Configurations" link || status=$?
			;;
		repair)
			INSTALL_STAGE_TOTAL=2; ui_stage_plan "Configurations" "Neovim"
			run_stage "Configurations" link || status=$?
			if ((status==0)); then run_stage "Neovim plugin sync and verification" install_neovim_plugins || status=$?; fi
			;;
		status)
			INSTALL_STAGE_TOTAL=1; ui_stage_plan "Diagnostics"
			run_stage "Installation status" check_installation || status=$?
			;;
		--deja)
			INSTALL_STAGE_TOTAL=1; ui_stage_plan "Deja source build"
			run_stage "Deja source build" install_deja || status=$?
			;;
		--cliamp)
			[[ "$PLATFORM" == freebsd ]] || { ui_error "CLIAMP source build is supported only on FreeBSD"; return 2; }
			INSTALL_STAGE_TOTAL=1; ui_stage_plan "CLIAMP source build"
			run_stage "CLIAMP source build" install_cliamp_freebsd || status=$?
			;;
		*) ui_error "Unsupported command: $INSTALL_COMMAND"; return 2;;
	esac
	return "$status"
}

installer_main() {
	detect_platform
	INSTALL_COMPLETED=() INSTALL_FAILED=() INSTALL_SKIPPED=()
	INSTALL_STARTED=$SECONDS INSTALL_STAGE_INDEX=0 INSTALL_STAGE_TOTAL=0
	INSTALL_FAILURE_LOG="" INSTALL_RUN_LOG="" INSTALL_CANCELLED=0
	trap 'ui_shutdown' EXIT
	trap 'installer_signal_exit INT 130' INT
	trap 'installer_signal_exit TERM 143' TERM
	trap 'installer_signal_exit HUP 129' HUP
	trap 'installer_signal_exit QUIT 131' QUIT

	ui_init
	ui_begin "$PLATFORM"
	if (($#==0)) && ((UI_INTERACTIVE)); then
		if ui_menu; then
			case "$UI_MENU_RESULT" in
				all) set -- full;;
				packages) set -- packages;;
				link) set -- link;;
				repair) set -- repair;;
				check) set -- status;;
				preview) set -- full --dry-run;;
				deja) set -- --deja;;
				cliamp) set -- --cliamp;;
				*) INSTALL_CANCELLED=1; print_final_report 0; return 0;;
			esac
		else INSTALL_CANCELLED=1; print_final_report 0; return 0; fi
	fi
	parse_installer_args "$@" || return $?
	[[ "$INSTALL_COMMAND" == help ]] && return 0
	prepare_run_log
	ui_heading "$INSTALL_COMMAND"
	ui_kv "Platform" "$PLATFORM"
	ui_kv "Profile" "$INSTALL_PROFILE"
	[[ -z "$INSTALL_RUN_LOG" ]] || ui_kv "Log" "$INSTALL_RUN_LOG"

	if [[ "$INSTALL_COMMAND" == status ]]; then
		installer_run_selected
		local result=$?
		print_final_report "$result"
		return "$result"
	fi

	print_install_plan || return 1
	if ((INSTALL_DRY_RUN)); then
		printf '\nDry run complete. No changes were made.\n'
		print_final_report 0
		return 0
	fi
	if ((!INSTALL_YES)); then
		if ((!UI_INTERACTIVE)); then
			ui_warn "Non-interactive mode requires --yes before making changes. Re-run with --yes."
			print_final_report 0
			return 0
		fi
		ui_confirm "Proceed with $INSTALL_COMMAND for $PLATFORM ($INSTALL_PROFILE)?" yes || {
			INSTALL_CANCELLED=1
			print_final_report 0
			return 0
		}
	fi

	local run_status=0
	if installer_run_selected; then run_status=0; else run_status=$?; fi
	print_final_report "$run_status"
	return "$run_status"
}
