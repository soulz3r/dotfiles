#!/usr/bin/env bash
ui_menu() {
	local choice
	((UI_INTERACTIVE)) || return 1
	UI_MENU_VERBOSE=0
	ui_transition MENU || return 1
	while :; do
		ui_header "dotfiles" >/dev/tty
		printf '\nWhat do you want to do?\nEnter selects Full setup.\nUnmanaged files are kept unless you choose --force or --ask.\n' >/dev/tty
		printf '  1  Full setup                 Packages + configs + Neovim\n  2  Packages only              Install / update packages and tools\n  3  Link configurations        Symlink managed configs\n  4  Repair                     Re-link + re-sync plugins\n  5  Status                     Read-only diagnosis\n  6  Advanced                   Optional builds and settings\n  q  Quit\n\n  > ' >/dev/tty
		IFS= read -r choice </dev/tty || return 1
		case "$choice" in
			1|'') UI_MENU_RESULT=all; return 0;;
			2) UI_MENU_RESULT=packages; return 0;;
			3) UI_MENU_RESULT=link; return 0;;
			4) UI_MENU_RESULT=repair; return 0;;
			5) UI_MENU_RESULT=check; return 0;;
			6)
				if ui_advanced_menu; then return 0; else ui_transition MENU || return 1; fi
				;;
			q|Q) UI_MENU_RESULT=exit; return 0;;
			"$UI_ESCAPE") UI_MENU_RESULT=exit; return 0;;
			*) printf 'Choose 1-6 or q.\n' >/dev/tty;;
		esac
	done
}
ui_advanced_menu() {
	local choice verbose_label
	ui_transition ADVANCED || return 1
	while :; do
		ui_header "Advanced" >/dev/tty
		if ((UI_MENU_VERBOSE)); then verbose_label=on; else verbose_label=off; fi
		printf '\n  1  Dry-run / show plan only\n  2  Choose profile (terminal / desktop / minimal)\n  3  Optional source builds (Deja, CLIAMP, fonts, yt-dlp)\n  4  Force overwrite mode\n  5  Verbose logging [%s]\n  6  Target specific components\n' "$verbose_label" >/dev/tty
		if [[ "$UI_PLATFORM" == arch ]]; then printf '  7  Choose compositor (i3 / Hyprland)\n' >/dev/tty; fi
		printf '  b  Back\n\n  > ' >/dev/tty
		IFS= read -r choice </dev/tty || return 1
		case "$choice" in
			1) UI_MENU_RESULT=preview; return 0;;
			2)
				printf 'Profile: 1 terminal  2 desktop  3 minimal  b back\n  > ' >/dev/tty
				IFS= read -r choice </dev/tty || return 1
				case "$choice" in
					1) UI_MENU_RESULT=profile-terminal; return 0;;
					2) UI_MENU_RESULT=profile-desktop; return 0;;
					3) UI_MENU_RESULT=profile-minimal; return 0;;
					q|Q) UI_MENU_RESULT=exit; return 0;;
				esac
				;;
			3)
				printf 'Source build: 1 Deja  2 CLIAMP  3 fonts  4 managed yt-dlp  b back\n  > ' >/dev/tty
				IFS= read -r choice </dev/tty || return 1
				case "$choice" in
					1) UI_MENU_RESULT=deja; return 0;;
					2) UI_MENU_RESULT=cliamp; return 0;;
					3) UI_MENU_RESULT=fonts; return 0;;
					4) UI_MENU_RESULT=ytdlp; return 0;;
					q|Q) UI_MENU_RESULT=exit; return 0;;
				esac
				;;
			4) UI_MENU_RESULT=force; return 0;;
			5)
				if ((UI_MENU_VERBOSE)); then UI_MENU_VERBOSE=0; else UI_MENU_VERBOSE=1; fi
				;;
			6)
				printf 'Component: 1 shells  2 editors  3 desktop  4 tools  b back\n  > ' >/dev/tty
				IFS= read -r choice </dev/tty || return 1
				case "$choice" in
					1) UI_MENU_RESULT=component-shells; return 0;;
					2) UI_MENU_RESULT=component-editors; return 0;;
					3) UI_MENU_RESULT=component-desktop; return 0;;
					4) UI_MENU_RESULT=component-tools; return 0;;
					q|Q) UI_MENU_RESULT=exit; return 0;;
				esac
				;;
			7)
				printf 'Compositor: 1 i3  2 Hyprland  b back\n  > ' >/dev/tty
				IFS= read -r choice </dev/tty || return 1
				case "$choice" in
					1) UI_MENU_RESULT=compositor-i3; return 0;;
					2) UI_MENU_RESULT=compositor-hyprland; return 0;;
					b|"$UI_ESCAPE"|'') ;;
					q|Q) UI_MENU_RESULT=exit; return 0;;
				esac
				;;
			b|"$UI_ESCAPE"|'') return 1;;
			q|Q) UI_MENU_RESULT=exit; return 0;;
			*) printf 'Choose a listed number, b, or q.\n' >/dev/tty;;
		esac
	done
}
