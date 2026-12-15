#!/usr/bin/env bash
ui_summary() { ui_transition SUMMARY || return 1; ui_render_summary "$1"; }

ui_render_summary() {
	local status="$1" item elapsed elapsed_minutes elapsed_seconds report_title package_current=0 package_new=0 package_updated=0
	if [[ "$INSTALL_COMMAND" == full || "$INSTALL_COMMAND" == packages ]]; then
		package_current="$(package_installed_count)"
		package_new=$((package_current-${INSTALL_PACKAGE_ALREADY:-0}))
		((package_new<0)) && package_new=0
		package_updated="${INSTALL_PACKAGE_UPDATES:-0}"
	fi
	elapsed=$((SECONDS-INSTALL_STARTED))
	elapsed_minutes=$((elapsed/60)) elapsed_seconds=$((elapsed%60))
	case "$INSTALL_COMMAND" in full) report_title="Full setup";; packages) report_title="Packages";; link) report_title="Configurations";; repair) report_title="Repair";; status) report_title="Status";; --deja) report_title="Deja";; --cliamp) report_title="CLIAMP";; --fonts) report_title="Fonts";; --yt-dlp) report_title="Managed yt-dlp";; --gpp0-wakeup) report_title="GPP0 workaround";; *) report_title="${INSTALL_COMMAND^}";; esac
	if ((INSTALL_CANCELLED)); then ui_header "Cancelled"
	elif ((status==0)); then ui_header "Completed"
	else ui_header "Failed"; fi
	if ((elapsed_minutes>0)); then
		printf '\n%s finished in %dm %02ds\n' "$report_title" "$elapsed_minutes" "$elapsed_seconds"
	else
		printf '\n%s finished in %ds\n' "$report_title" "$elapsed_seconds"
	fi
	if ((INSTALL_DRY_RUN)); then printf '\nDry run complete. No changes were made.\n'; fi
	printf '\nResults\n'
	if [[ "$INSTALL_COMMAND" == full || "$INSTALL_COMMAND" == packages ]]; then
		if [[ "$PLATFORM" == termux ]]; then
			local package_already_current=$((${INSTALL_PACKAGE_ALREADY:-0}-package_updated))
			((package_already_current<0)) && package_already_current=0
			printf '  Packages          %s newly installed, %s updated, %s already current\n' "$package_new" "$package_updated" "$package_already_current"
		else
			printf '  Packages          %s newly installed, %s present before run\n' "$package_new" "${INSTALL_PACKAGE_ALREADY:-0}"
		fi
	fi
	if [[ "$INSTALL_COMMAND" == full || "$INSTALL_COMMAND" == link || "$INSTALL_COMMAND" == repair ]] && ((!INSTALL_DRY_RUN)); then
		printf '  Configurations    %s linked, %s already linked, %s preserved\n' "${INSTALL_LINKED_COUNT:-0}" "${INSTALL_ALREADY_LINKED_COUNT:-0}" "${INSTALL_LINK_SKIPPED_COUNT:-0}"
	fi
	printf '  %s %s stage(s) completed\n' "$UI_GLYPH_DONE" "${#INSTALL_COMPLETED[@]}"
	printf '  %s %s stage(s) failed\n' "$UI_GLYPH_FAILED" "${#INSTALL_FAILED[@]}"
	printf '  %s %s stage(s) skipped\n' "$UI_GLYPH_PENDING" "${#INSTALL_SKIPPED[@]}"
	for item in "${INSTALL_COMPLETED[@]}"; do printf '  %s %s\n' "$UI_GLYPH_DONE" "$item"; done
	for item in "${INSTALL_SKIPPED[@]}"; do printf '  %s %s\n' "$UI_GLYPH_PENDING" "$item"; done
	for item in "${INSTALL_FAILED[@]}"; do printf '  %s %s\n' "$UI_GLYPH_FAILED" "$item"; done
	if ((status==0 && !INSTALL_CANCELLED)); then
		if (("${#INSTALL_SKIPPED[@]}">0)); then printf '\nCompleted with skipped steps.\n'; else printf '\nCompleted successfully.\n'; fi
	elif ((INSTALL_CANCELLED)); then
		printf '\nCancelled. Completed work was not rolled back.\n'
	else
		printf '\nFinished with errors. Resolve the failed stage(s), then run ./install repair.\n'
	fi
	if [[ -n "$INSTALL_RUN_LOG" ]]; then
		printf '\nLog saved to: %s\n' "$INSTALL_RUN_LOG"
	elif ((INSTALL_DRY_RUN)); then
		printf '\nNo log written (dry run).\n'
	else
		printf '\nPersistent log unavailable; output above is the only retained report.\n'
	fi
	local -a next_steps=()
	if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]] && [[ -d "$HOME/.local/bin" ]] && find "$HOME/.local/bin" -maxdepth 1 -type f -perm -111 -print -quit 2>/dev/null | grep -q .; then
		next_steps+=("Add $HOME/.local/bin to PATH.")
	fi
	if [[ -n "${INSTALL_FONT_INSTALLED:-}" ]]; then next_steps+=("Run fc-cache -f if the new font does not appear."); fi
	next_steps+=("${INSTALL_NEXT_STEPS[@]}")
	if (("${#next_steps[@]}">0)); then
		printf '\nNext steps\n'
		for item in "${next_steps[@]}"; do printf '  %s %s\n' "$UI_GLYPH_BULLET" "$item"; done
	fi
}
