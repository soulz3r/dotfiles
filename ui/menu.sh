#!/usr/bin/env bash

ui_menu_has_optional() {
	local item="$1" current
	for current in "${UI_MENU_OPTIONAL[@]}"; do
		[[ "$current" == "$item" ]] && return 0
	done
	return 1
}

ui_menu_toggle_optional() {
	local item="$1" current
	local -a next=()
	if ui_menu_has_optional "$item"; then
		for current in "${UI_MENU_OPTIONAL[@]}"; do
			[[ "$current" == "$item" ]] || next+=("$current")
		done
		UI_MENU_OPTIONAL=("${next[@]}")
	else
		UI_MENU_OPTIONAL+=("$item")
	fi
}

ui_menu_back_or_quit() {
	case "$1" in
		b|B|"$UI_ESCAPE") return 1;;
		q|Q) UI_MENU_RESULT=exit; return 0;;
		*) return 2;;
	esac
}

ui_menu() {
	local choice
	((UI_INTERACTIVE)) || return 1
	UI_MENU_VERBOSE=0
	UI_MENU_DRY_RUN=0
	UI_MENU_PROFILE="${INSTALL_PROFILE:-desktop}"
	UI_MENU_COMPOSITOR="${INSTALL_COMPOSITOR:-hyprland}"
	UI_MENU_OVERWRITE=preserve
	UI_MENU_COMPONENT=""
	UI_MENU_OPTIONAL=()
	ui_transition MENU || return 1
	while :; do
		ui_header "dotfiles" >/dev/tty
		printf '\nWhat do you want to do?\nChoose an action. Nothing starts until you select it and confirm the plan.\nUnmanaged files are preserved by default.\n' >/dev/tty
		printf '  1  Full setup                 Packages + configs + Neovim\n  2  Packages only              Install / update packages and tools\n  3  Link configurations        Symlink managed configs\n  4  Repair                     Re-link + re-sync plugins\n  5  Status                     Read-only diagnosis\n  6  Advanced settings           Configure a full setup\n  q  Quit\n\n  > ' >/dev/tty
		IFS= read -r choice </dev/tty || return 1
		case "$choice" in
			1) UI_MENU_RESULT=all; return 0;;
			2) UI_MENU_RESULT=packages; return 0;;
			3) UI_MENU_RESULT=link; return 0;;
			4) UI_MENU_RESULT=repair; return 0;;
			5) UI_MENU_RESULT=check; return 0;;
			6)
				if ui_advanced_menu; then return 0; else ui_transition MENU || return 1; fi
				;;
			q|Q|"$UI_ESCAPE") UI_MENU_RESULT=exit; return 0;;
			'') printf 'Choose a numbered action or q to quit.\n' >/dev/tty;;
			*) printf 'Choose 1-6 or q.\n' >/dev/tty;;
		esac
	done
}

ui_advanced_menu() {
	local choice profile_label overwrite_label verbose_label dry_label optional_label component_label
	local -a optional_choices=()
	ui_transition ADVANCED || return 1
	while :; do
		ui_header "Advanced settings" >/dev/tty
		profile_label="$UI_MENU_PROFILE"
		case "$UI_MENU_OVERWRITE" in
			preserve) overwrite_label="Preserve unmanaged";;
			ask) overwrite_label="Ask before replacing";;
			force) overwrite_label="Back up and replace";;
		esac
		if ((UI_MENU_VERBOSE)); then verbose_label=on; else verbose_label=off; fi
		if ((UI_MENU_DRY_RUN)); then dry_label=on; else dry_label=off; fi
		if [[ -n "$UI_MENU_COMPONENT" ]]; then component_label="$UI_MENU_COMPONENT"; else component_label=all; fi
		if (("${#UI_MENU_OPTIONAL[@]}">0)); then optional_label="${UI_MENU_OPTIONAL[*]}"; else optional_label=none; fi
		printf '\n  Profile          %s\n  Overwrite        %s\n  Verbose logging  %s\n  Dry run          %s\n  Components       %s\n  Optional stages  %s\n' "$profile_label" "$overwrite_label" "$verbose_label" "$dry_label" "$component_label" "$optional_label" >/dev/tty
		printf '\n  1  Change profile\n  2  Overwrite behavior\n  3  Toggle verbose logging\n  4  Toggle dry-run\n  5  Optional stages\n  6  Components to link\n' >/dev/tty
		if [[ "$UI_PLATFORM" == arch ]]; then printf '  7  Choose compositor (%s)\n' "$UI_MENU_COMPOSITOR" >/dev/tty; fi
		printf '  c  Continue with these settings\n  b  Back\n  q  Quit\n\n  > ' >/dev/tty
		IFS= read -r choice </dev/tty || return 1
		case "$choice" in
			1)
				printf 'Profile: 1 terminal  2 minimal' >/dev/tty
				[[ "$UI_PLATFORM" == termux ]] || printf '  3 desktop' >/dev/tty
				printf '  b back\n  > ' >/dev/tty
				IFS= read -r choice </dev/tty || return 1
				case "$choice" in
					1) UI_MENU_PROFILE=terminal;;
					2) UI_MENU_PROFILE=minimal;;
					3) if [[ "$UI_PLATFORM" == termux ]]; then printf 'Desktop profile is not supported on Termux.\n' >/dev/tty; else UI_MENU_PROFILE=desktop; fi;;
					b|B|"$UI_ESCAPE"|'') ;;
					q|Q) UI_MENU_RESULT=exit; return 0;;
					*) printf 'Invalid profile choice.\n' >/dev/tty;;
				esac
				;;
			2)
				printf 'Overwrite: 1 preserve (safest)  2 ask before replacing  3 back up and replace  b back\n  > ' >/dev/tty
				IFS= read -r choice </dev/tty || return 1
				case "$choice" in
					1) UI_MENU_OVERWRITE=preserve;;
					2) UI_MENU_OVERWRITE=ask;;
					3) UI_MENU_OVERWRITE=force;;
					b|B|"$UI_ESCAPE"|'') ;;
					q|Q) UI_MENU_RESULT=exit; return 0;;
					*) printf 'Invalid overwrite choice.\n' >/dev/tty;;
				esac
				;;
			3) ((UI_MENU_VERBOSE)) && UI_MENU_VERBOSE=0 || UI_MENU_VERBOSE=1;;
			4) ((UI_MENU_DRY_RUN)) && UI_MENU_DRY_RUN=0 || UI_MENU_DRY_RUN=1;;
			5)
				optional_choices=(--deja)
				[[ "$UI_PLATFORM" == arch || "$UI_PLATFORM" == freebsd ]] && optional_choices+=(--cliamp --fonts)
				[[ "$UI_PLATFORM" == freebsd ]] && optional_choices+=(--yt-dlp)
				[[ "$UI_PLATFORM" == arch ]] && optional_choices+=(--gpp0-wakeup)
				while :; do
					printf 'Optional stages (select a number to toggle):\n' >/dev/tty
					local index=0 item state
					for item in "${optional_choices[@]}"; do
						index=$((index+1)); state=off
						ui_menu_has_optional "$item" && state=on
						printf '  %s  %-14s [%s]\n' "$index" "$item" "$state" >/dev/tty
					done
					printf '  b  Back\n  q  Quit\n  > ' >/dev/tty
					IFS= read -r choice </dev/tty || return 1
					case "$choice" in
						b|B|"$UI_ESCAPE"|'') break;;
						q|Q) UI_MENU_RESULT=exit; return 0;;
						[1-9])
							if ((choice>=1 && choice<=${#optional_choices[@]})); then ui_menu_toggle_optional "${optional_choices[choice-1]}"; else printf 'Invalid optional-stage choice.\n' >/dev/tty; fi
							;;
						*) printf 'Choose a listed number, b, or q.\n' >/dev/tty;;
					esac
				done
				;;
			6)
				printf 'Component: 1 shells  2 editors  3 tools  4 codex' >/dev/tty
				[[ "$UI_PLATFORM" == termux ]] || printf '  5 desktop' >/dev/tty
				printf '  6 all  b back\n  > ' >/dev/tty
				IFS= read -r choice </dev/tty || return 1
				case "$choice" in
					1) UI_MENU_COMPONENT=shells;;
					2) UI_MENU_COMPONENT=editors;;
					3) UI_MENU_COMPONENT=tools;;
					4) UI_MENU_COMPONENT=codex;;
					5) if [[ "$UI_PLATFORM" == termux ]]; then printf 'Desktop component is not supported on Termux.\n' >/dev/tty; else UI_MENU_COMPONENT=desktop; fi;;
					6) UI_MENU_COMPONENT="";;
					b|B|"$UI_ESCAPE"|'') ;;
					q|Q) UI_MENU_RESULT=exit; return 0;;
					*) printf 'Invalid component choice.\n' >/dev/tty;;
				esac
				;;
			7)
				if [[ "$UI_PLATFORM" != arch ]]; then printf 'Compositor selection is only available on Arch.\n' >/dev/tty; continue; fi
				printf 'Compositor: 1 i3  2 Hyprland  b back\n  > ' >/dev/tty
				IFS= read -r choice </dev/tty || return 1
				case "$choice" in
					1) UI_MENU_COMPOSITOR=i3;;
					2) UI_MENU_COMPOSITOR=hyprland;;
					b|B|"$UI_ESCAPE"|'') ;;
					q|Q) UI_MENU_RESULT=exit; return 0;;
					*) printf 'Invalid compositor choice.\n' >/dev/tty;;
				esac
				;;
			c|C) UI_MENU_RESULT=advanced-run; return 0;;
			b|B|"$UI_ESCAPE") return 1;;
			q|Q) UI_MENU_RESULT=exit; return 0;;
			'') printf 'Choose a setting, c to continue, b to go back, or q to quit.\n' >/dev/tty;;
			*) printf 'Choose a listed option, c, b, or q.\n' >/dev/tty;;
		esac
	done
}
