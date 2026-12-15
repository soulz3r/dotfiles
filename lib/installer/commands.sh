#!/usr/bin/env bash
show_help() {
	cat <<'EOF'
Usage: ./install [command] [options]
Commands: full, packages, link, repair, status
Options: --dry-run --yes --force --ask --verbose --quiet --profile NAME
         --deja --cliamp --fonts --yt-dlp --gpp0-wakeup --component NAME -h/--help
EOF
}
parse_installer_args() {
	INSTALL_COMMAND="" INSTALL_COMMAND_SET=0 INSTALL_DRY_RUN=0 INSTALL_YES=0 INSTALL_VERBOSE=0 INSTALL_QUIET=0
	INSTALL_FORCE=0 INSTALL_ASK=0 INSTALL_COMPONENT="" INSTALL_PROFILE="${INSTALL_PROFILE:-desktop}" INSTALL_OPTIONAL=()
	while (($#)); do
		case "$1" in
			full|packages|link|repair|status)
				[[ -z "$INSTALL_COMMAND" ]] || { ui_error "Only one primary command may be selected"; return 2; }
				INSTALL_COMMAND="$1"; INSTALL_COMMAND_SET=1;;
			-i|--install) INSTALL_COMMAND=packages; INSTALL_COMMAND_SET=1;;
			-l|--link) INSTALL_COMMAND=link; INSTALL_COMMAND_SET=1;;
			-r|--repair) INSTALL_COMMAND=repair; INSTALL_COMMAND_SET=1;;
			-c|--check) INSTALL_COMMAND=status; INSTALL_COMMAND_SET=1;;
			-d|--deja) INSTALL_OPTIONAL+=("--deja");;
			--cliamp|--fonts|--yt-dlp|--gpp0-wakeup) INSTALL_OPTIONAL+=("$1");;
			--dry-run) INSTALL_DRY_RUN=1;;
			--yes|-y) INSTALL_YES=1;;
			--verbose|-v) INSTALL_VERBOSE=1;;
			--quiet|-q) INSTALL_QUIET=1;;
			--force) INSTALL_FORCE=1;;
			--ask) INSTALL_ASK=1;;
			--profile)
				(($#>=2)) || { ui_error "--profile requires a name"; return 2; }
				INSTALL_PROFILE="$2"; shift
				case "$INSTALL_PROFILE" in terminal|minimal) ;; desktop) [[ "$PLATFORM" != termux ]] || { ui_error "The desktop profile is not supported on Termux"; return 2; };; *) ui_error "Unknown profile: $INSTALL_PROFILE"; return 2;; esac;;
			--component)
				(($#>=2)) || { ui_error "--component requires a name"; return 2; }
				INSTALL_COMPONENT="$2"; shift
				case "$INSTALL_COMPONENT" in shells|editors|desktop|tools) ;; *) ui_error "Unknown component: $INSTALL_COMPONENT"; return 2;; esac;;
			-h|--help) show_help; INSTALL_COMMAND=help; return 0;;
			*) ui_error "Unknown option: $1"; show_help >&2; return 2;;
		esac
		shift
	done
	if ((INSTALL_COMMAND_SET==0)) && (("${#INSTALL_OPTIONAL[@]}"==1)); then
		INSTALL_COMMAND="${INSTALL_OPTIONAL[0]}"
		INSTALL_OPTIONAL=()
	else
		[[ -n "$INSTALL_COMMAND" ]] || INSTALL_COMMAND=full
	fi
	if ((INSTALL_FORCE && INSTALL_ASK)); then ui_error "--force and --ask cannot be used together"; return 2; fi
	if ((INSTALL_YES && INSTALL_ASK)); then ui_error "--yes and --ask cannot be used together"; return 2; fi
	if ((INSTALL_VERBOSE && INSTALL_QUIET)); then ui_error "--verbose and --quiet cannot be used together"; return 2; fi
	UI_YES="$INSTALL_YES" UI_VERBOSE="$INSTALL_VERBOSE" UI_QUIET="$INSTALL_QUIET"
	UI_FORCE="$INSTALL_FORCE" UI_ASK="$INSTALL_ASK"
	export UI_YES UI_VERBOSE UI_QUIET UI_FORCE UI_ASK INSTALL_PROFILE
}
