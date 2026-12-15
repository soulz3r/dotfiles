#!/usr/bin/env bash

show_help() {
	cat <<'EOF'
Usage: ./install [option]

Run without options to install packages and link configurations.

Options:
  -i, --install   Install platform packages and supported tools
  -l, --link      Link dotfile configurations
  -r, --repair    Repair links and synchronize Neovim plugins
  -c, --check     Diagnose the current installation without changing it
      --dry-run   Preview the default installation without changing anything
  -d, --deja      Build and install Deja from its pinned source release
      --cliamp    Build and install CLIAMP from source on FreeBSD
      --gpp0-wakeup  Enable the optional Arch/systemd GPP0 workaround
  -h, --help      Show this help
EOF
}

do_stuff() {
	if (($# == 1)) && [[ "$1" == "-h" || "$1" == "--help" ]]; then
		show_help
		return 0
	fi
	ui_banner
	ui_kv "Platform" "$PLATFORM"
	ui_kv "Repository" "$PROJECT_ROOT"
	ui_rule

	local confirm_packages=0 requested_action
	if (( $# == 0 )); then
		confirm_packages=1
	else
		for requested_action in "$@"; do
			case "$requested_action" in
				i|-i|--install|--repair|-r) confirm_packages=1 ;;
			esac
		done
	fi
	if ((UI_INTERACTIVE && confirm_packages)); then
		if ! ui_confirm "Install or update $PLATFORM packages and managed tools?"; then
			INSTALL_CANCELLED=1
			ui_info "Package installation cancelled; no package changes were made."
			return 0
		fi
	fi

	if (($# == 0)); then
		INSTALL_STAGE_TOTAL=3
		local status=0
		run_stage "Package installation" install_tools || status=1
		run_stage "Configuration linking" link || status=1
		run_stage "Neovim plugin synchronization" install_neovim_plugins || status=1
		return "$status"
	fi

	if (($# == 1)); then
		case "$1" in
			--dry-run) INSTALL_STAGE_TOTAL=1; run_stage "Preview installation" print_install_plan; return $? ;;
			--check | -c) INSTALL_STAGE_TOTAL=1; run_stage "Installation diagnostics" check_installation; return $? ;;
			--repair | -r) INSTALL_STAGE_TOTAL=3; local status=0; run_stage "Package and tool repair" install_tools || status=1; run_stage "Configuration repair" link || status=1; run_stage "Neovim plugin synchronization" install_neovim_plugins || status=1; return "$status" ;;
		esac
	fi

	local action
	INSTALL_STAGE_TOTAL=$#
	for action in "$@"; do
		case "$action" in
		i | -i | --install)
			run_stage "Package installation" install_tools || return 1
			;;
		l | -l | --link)
			run_stage "Configuration linking" link || return 1
			;;
		d | -d | --deja)
			run_stage "Deja source build" install_deja || return 1
			;;
		--cliamp)
			if [[ "$PLATFORM" != freebsd ]]; then ui_error "CLIAMP source build is only supported on FreeBSD"; return 1; fi
			run_stage "CLIAMP source build" install_cliamp_freebsd || return 1
			;;
		--gpp0-wakeup)
			run_stage "Optional GPP0 wakeup workaround" install_gpp0_wakeup_fix || return 1
			;;
		*)
			ui_error "Unknown option: $action"
			INSTALL_FAILED+=("Unknown option: $action")
			return 1
			;;
		esac
	done
}

if (($# == 1)) && [[ "$1" == "-h" || "$1" == "--help" ]]; then
	show_help
	exit 0
fi
