#!/usr/bin/env bash

show_help() {
	cat <<'EOF'
Usage: ./install [command] [options]

Commands:
  full              Packages + configurations + Neovim (default)
  packages          Install / update platform packages and required tools
  link              Link managed configurations
  repair            Re-link configurations and synchronize Neovim plugins
  status            Read-only installation diagnosis

Options:
  --dry-run         Print the plan without changing anything
  --yes             Accept the plan and safe defaults (non-interactive)
  --force           Replace conflicting unmanaged files without asking
  --ask             Ask before replacing conflicting unmanaged files
  --verbose         Show complete stage output
  --quiet           Show failures and the final summary only
  --profile NAME    Select terminal, desktop, or minimal profile
  --deja            Optional Deja source build
  --cliamp          Optional FreeBSD CLIAMP source build
  -h, --help        Show this help

Examples:
  ./install full --yes
  ./install packages --yes
  ./install status
  ./install repair --yes
  ./install full --dry-run
EOF
}

parse_installer_args() {
	INSTALL_COMMAND=""
	INSTALL_DRY_RUN=0 INSTALL_YES=0 INSTALL_VERBOSE=0 INSTALL_QUIET=0
	INSTALL_FORCE=0 INSTALL_ASK=0 INSTALL_PROFILE="${INSTALL_PROFILE:-desktop}"
	INSTALL_OPTIONAL=()
	while (($#)); do
		case "$1" in
			full|packages|link|repair|status|--deja|--cliamp)
				if [[ "$1" == --deja || "$1" == --cliamp ]]; then INSTALL_OPTIONAL+=("$1")
				elif [[ -z "$INSTALL_COMMAND" ]]; then INSTALL_COMMAND="$1"
				else ui_error "Only one primary command may be selected"; return 2; fi
				;;
			--dry-run) INSTALL_DRY_RUN=1;;
			--yes|-y) INSTALL_YES=1;;
			--verbose|-v) INSTALL_VERBOSE=1;;
			--quiet|-q) INSTALL_QUIET=1;;
			--force) INSTALL_FORCE=1;;
			--ask) INSTALL_ASK=1;;
			--profile)
				(($#>=2)) || { ui_error "--profile requires a name"; return 2; }
				INSTALL_PROFILE="$2"; shift
				case "$INSTALL_PROFILE" in terminal|desktop|minimal) ;; *) ui_error "Unknown profile: $INSTALL_PROFILE"; return 2;; esac
				;;
			-h|--help) show_help; INSTALL_COMMAND=help; return 0;;
			*) ui_error "Unknown option: $1"; show_help >&2; return 2;;
		esac
		shift
	done
	[[ -n "$INSTALL_COMMAND" ]] || INSTALL_COMMAND=full
	if ((INSTALL_FORCE && INSTALL_ASK)); then ui_error "--force and --ask cannot be used together"; return 2; fi
	UI_YES="$INSTALL_YES" UI_VERBOSE="$INSTALL_VERBOSE" UI_QUIET="$INSTALL_QUIET"
	UI_FORCE="$INSTALL_FORCE" UI_ASK="$INSTALL_ASK"
	export UI_YES UI_VERBOSE UI_QUIET UI_FORCE UI_ASK INSTALL_PROFILE
}
