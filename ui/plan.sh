#!/usr/bin/env bash
ui_show_plan() {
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
