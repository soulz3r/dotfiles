#!/usr/bin/env bash
show_help() {
	local topic="${1:-}"
	cat <<'EOF'
Usage:
  ./install [command] [options]
  ./install help [command]

Commands:
  full       Install/update packages, link configs, and sync Neovim.
  packages   Refresh package metadata, upgrade, and install required packages.
  link       Link managed configuration files without installing packages.
  repair     Repair configuration links and synchronize Neovim plugins.
  status     Run read-only installation diagnostics.
  deja       Build and install Deja from source.
  cliamp     Install CLIAMP (FreeBSD build / Arch AUR).
  fonts      Install Maple Mono.
  yt-dlp     Set up the managed yt-dlp environment (FreeBSD).
  gpp0-wakeup Enable the optional Arch GPP0 workaround.

Profiles:
  minimal    Core packages and the smallest configuration set.
  terminal  Shell, editor, terminal, and CLI tools.
  desktop   Terminal profile plus the selected desktop environment.

Options:
  --profile minimal|terminal|desktop
  --compositor i3|hyprland   Arch desktop only; defaults to Hyprland.
  --dry-run                  Print the plan without making changes.
  --yes                      Approve the planned changes (required without a TTY).
  --force                    Back up and replace unmanaged destinations.
  --ask                      Confirm once (interactive only) before replacing unmanaged destinations.
  --verbose                  Stream stage output as it runs.
  --quiet                    Suppress routine progress.
  --component NAME           Link only shells, editors, desktop, tools, or codex.
  Optional stages:
  --deja                     Build Deja from source.
  --cliamp                   Install CLIAMP (FreeBSD build / Arch AUR).
  --fonts                    Install Maple Mono.
  --yt-dlp                   Set up managed yt-dlp (FreeBSD).
  --gpp0-wakeup               Enable the optional Arch GPP0 workaround.
  -h, --help                 Show this help.

Defaults:
  desktop on Arch and FreeBSD; terminal on Termux.
  Arch desktop defaults to Hyprland; FreeBSD desktop uses i3.

Safety:
  Unmanaged files are preserved by default. --force makes a backup before
  replacement; --ask requests one batch confirmation. Mutating commands show a plan
  before confirmation. --dry-run does not mutate the system.
  Stage logs are stored under $XDG_STATE_HOME/dotfiles/logs/.
EOF
	if [[ -n "$topic" ]]; then
		case "$topic" in
			full) printf '\nRuns package reconciliation, configuration linking, and Neovim plugin verification. Optional stages run after the base stages.\n';;
			packages) printf '\nRefreshes package metadata, updates installed requested packages, and installs missing packages.\n';;
			link) printf '\nLinks the selected profile without changing package state. Unmanaged destinations are preserved by default.\n';;
			repair) printf '\nRepairs managed links and synchronizes Neovim plugins.\n';;
			status) printf '\nRuns read-only checks for requested packages, required executables, and managed paths.\n';;
			deja|--deja) printf '\nBuilds and installs Deja from its pinned source release.\n';;
			cliamp|--cliamp) printf '\nInstalls CLIAMP using the supported platform-specific method.\n';;
			fonts|--fonts) printf '\nInstalls the optional Maple Mono font package.\n';;
			yt-dlp|--yt-dlp) printf '\nCreates or updates the managed FreeBSD yt-dlp environment.\n';;
			gpp0-wakeup|--gpp0-wakeup) printf '\nEnables the optional Arch GPP0 wakeup workaround.\n';;
			*) printf '\nUnknown help topic: %s\n' "$topic" >&2; return 2;;
		esac
	fi
}
parse_installer_args() {
	if [[ "${1:-}" == help ]]; then
		show_help "${2:-}"
		INSTALL_COMMAND=help
		return 0
	fi
	INSTALL_COMMAND="" INSTALL_COMMAND_SET=0 INSTALL_DRY_RUN=0 INSTALL_YES=0 INSTALL_VERBOSE=0 INSTALL_QUIET=0
	INSTALL_FORCE=0 INSTALL_ASK=0 INSTALL_COMPONENT="" INSTALL_PROFILE="${INSTALL_PROFILE:-desktop}" INSTALL_COMPOSITOR="${INSTALL_COMPOSITOR:-hyprland}" INSTALL_OPTIONAL=()
	while (($#)); do
		case "$1" in
			full|packages|link|repair|status)
				[[ -z "$INSTALL_COMMAND" ]] || { ui_error "Only one primary command may be selected"; return 2; }
				INSTALL_COMMAND="$1"; INSTALL_COMMAND_SET=1;;
			deja|cliamp|fonts|yt-dlp|gpp0-wakeup)
				[[ -z "$INSTALL_COMMAND" ]] || { ui_error "Only one primary command may be selected"; return 2; }
				case "$1" in
					deja) INSTALL_COMMAND=--deja;;
					cliamp) INSTALL_COMMAND=--cliamp;;
					fonts) INSTALL_COMMAND=--fonts;;
					yt-dlp) INSTALL_COMMAND=--yt-dlp;;
					gpp0-wakeup) INSTALL_COMMAND=--gpp0-wakeup;;
				esac
				INSTALL_COMMAND_SET=1;;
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
				case "$INSTALL_PROFILE" in terminal|minimal) ;; desktop) [[ "${PLATFORM:-unknown}" != termux ]] || { ui_error "The desktop profile is not supported on Termux"; return 2; };; *) ui_error "Unknown profile: $INSTALL_PROFILE"; return 2;; esac;;
			--compositor)
				(($#>=2)) || { ui_error "--compositor requires i3 or hyprland"; return 2; }
				INSTALL_COMPOSITOR="$2"; shift
				case "$INSTALL_COMPOSITOR" in i3|hyprland) ;; *) ui_error "Unknown compositor: $INSTALL_COMPOSITOR"; return 2;; esac
				;;
			--component)
				(($#>=2)) || { ui_error "--component requires a name"; return 2; }
				INSTALL_COMPONENT="$2"; shift
				case "$INSTALL_COMPONENT" in shells|editors|desktop|tools|codex) ;; *) ui_error "Unknown component: $INSTALL_COMPONENT"; return 2;; esac;;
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
	local optional_action
	local -a selected_optional=()
	if [[ "$INSTALL_COMMAND" == --* ]]; then
		selected_optional=("$INSTALL_COMMAND" "${INSTALL_OPTIONAL[@]}")
	else
		selected_optional=("${INSTALL_OPTIONAL[@]}")
	fi
	for optional_action in "${selected_optional[@]}"; do
		case "$optional_action:${PLATFORM:-unknown}" in
			--deja:*) ;;
			--cliamp:arch|--cliamp:freebsd) ;;
			--fonts:arch|--fonts:freebsd) ;;
			--yt-dlp:freebsd) ;;
			--gpp0-wakeup:arch) ;;
			--cliamp:*|--fonts:*|--yt-dlp:*|--gpp0-wakeup:*)
				ui_error "$optional_action is not supported on ${PLATFORM:-unknown}"
				return 2
				;;
		esac
	done
	if [[ "$INSTALL_PROFILE" == desktop && "${PLATFORM:-unknown}" == freebsd && "$INSTALL_COMPOSITOR" != i3 ]]; then ui_error "FreeBSD desktop support uses i3; --compositor hyprland is not supported"; return 2; fi
	if [[ "$INSTALL_COMMAND" == status && "${#INSTALL_OPTIONAL[@]}" -gt 0 ]]; then
		ui_error "Optional installation stages cannot be combined with the read-only status command"
		return 2
	fi
	if ((INSTALL_FORCE && INSTALL_ASK)); then ui_error "--force and --ask cannot be used together"; return 2; fi
	if ((INSTALL_ASK)) && ((!UI_INTERACTIVE)); then ui_error "--ask requires an interactive terminal; use --force for unattended replacement"; return 2; fi
	if ((INSTALL_YES && INSTALL_ASK)); then ui_error "--yes and --ask cannot be used together"; return 2; fi
	if ((INSTALL_VERBOSE && INSTALL_QUIET)); then ui_error "--verbose and --quiet cannot be used together"; return 2; fi
	UI_YES="$INSTALL_YES" UI_VERBOSE="$INSTALL_VERBOSE" UI_QUIET="$INSTALL_QUIET"
	UI_FORCE="$INSTALL_FORCE" UI_ASK="$INSTALL_ASK"
	export UI_YES UI_VERBOSE UI_QUIET UI_FORCE UI_ASK INSTALL_PROFILE INSTALL_COMPOSITOR
}
