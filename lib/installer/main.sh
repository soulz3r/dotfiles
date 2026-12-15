#!/usr/bin/env bash

installer_signal_exit() {
	local signal="$1" status="$2"
	if ((UI_RAW_INPUT_ACTIVE)); then
		UI_PENDING_SIGNAL_STATUS="$status"
		return 0
	fi
	trap - EXIT INT TERM HUP QUIT
	ui_shutdown
	exit "$status"
}
trap 'ui_shutdown' EXIT
trap 'installer_signal_exit INT 130' INT
trap 'installer_signal_exit TERM 143' TERM
trap 'installer_signal_exit HUP 129' HUP
trap 'installer_signal_exit QUIT 131' QUIT
ui_init
ui_begin "$PLATFORM"
prepare_run_log

# Keep the original automatic behavior outside a real interactive terminal.
if (($# == 0)) && ((UI_INTERACTIVE)); then
	ui_menu || { ui_error "Could not initialize the interactive menu"; exit 1; }
	case "$UI_MENU_RESULT" in
		all) set -- ;;
		packages) set -- --install ;;
		link) set -- --link ;;
		repair) set -- --repair ;;
		check) set -- --check ;;
		preview) set -- --dry-run ;;
		deja) set -- --deja ;;
		*) INSTALL_CANCELLED=1; ui_info "Installation cancelled"; ui_shutdown; trap - EXIT; print_final_report 0; exit 0 ;;
	esac
fi

run_status=0
if do_stuff "$@"; then
	print_install_report || run_status=$?
else
	run_status=$?
	print_install_report || true
fi

# Restore the user's terminal first, then leave a readable report on the
# normal screen. The alternate-screen dashboard is not the only record.
ui_shutdown
trap - EXIT
print_final_report "$run_status"
exit "$run_status"

installer_main() {
	if (($# == 1)) && [[ "$1" == "-h" || "$1" == "--help" ]]; then
		show_help
		return 0
	fi

	detect_platform
	INSTALL_COMPLETED=()
	INSTALL_FAILED=()
	INSTALL_STARTED=$SECONDS
	INSTALL_STAGE_INDEX=0
	INSTALL_STAGE_TOTAL=0
	INSTALL_FAILURE_LOG=""
	INSTALL_RUN_LOG=""
	INSTALL_CANCELLED=0

	trap 'ui_shutdown' EXIT
	trap 'installer_signal_exit INT 130' INT
	trap 'installer_signal_exit TERM 143' TERM
	trap 'installer_signal_exit HUP 129' HUP
	trap 'installer_signal_exit QUIT 131' QUIT

	ui_init
	ui_begin "$PLATFORM"
	prepare_run_log

	# Keep automatic full-install behavior outside a real interactive terminal.
	if (($# == 0)) && ((UI_INTERACTIVE)); then
		ui_menu || { ui_error "Could not initialize the interactive menu"; return 1; }
		case "$UI_MENU_RESULT" in
			all) set -- ;;
			packages) set -- --install ;;
			link) set -- --link ;;
			repair) set -- --repair ;;
			check) set -- --check ;;
			preview) set -- --dry-run ;;
			deja) set -- --deja ;;
			*) INSTALL_CANCELLED=1; ui_info "Installation cancelled"; ui_shutdown; trap - EXIT; print_final_report 0; return 0 ;;
		esac
	fi

	local run_status=0
	if do_stuff "$@"; then
		print_install_report || run_status=$?
	else
		run_status=$?
		print_install_report || true
	fi

	# Restore the user's terminal before writing the persistent summary.
	ui_shutdown
	trap - EXIT
	print_final_report "$run_status"
	return "$run_status"
}
