#!/usr/bin/env bash
ui_stage_plan() {
	UI_STAGE_TOTAL="$#"; UI_STAGE_NAMES=(); UI_STAGE_STATES=(); UI_STAGE_RENDERED=0
	local x
	for x in "$@"; do UI_STAGE_NAMES+=("$x"); UI_STAGE_STATES+=(pending); done
}
ui_stage() {
	local index="$1" total="$2" label="$3" i state glyph
	ui_transition RUNNING || return 1
	UI_STAGE_TOTAL="$total"; UI_SECTION="$label"
	while (("${#UI_STAGE_NAMES[@]}"<index)); do UI_STAGE_NAMES+=("Stage ${#UI_STAGE_NAMES[@]}"); UI_STAGE_STATES+=(pending); done
	UI_STAGE_NAMES[index-1]="$label"; UI_STAGE_STATES[index-1]=running
	if ((!UI_QUIET)); then
		if ((UI_STAGE_RENDERED==0)); then
			local title
			case "$INSTALL_COMMAND" in
				full) title="Full setup";;
				packages) title="Packages";;
				link) title="Link configurations";;
				repair) title="Repair";;
				status) title="Status";;
				--deja) title="Deja";;
				--cliamp) title="CLIAMP";;
				--fonts) title="Fonts";;
				--yt-dlp) title="Managed yt-dlp";;
				--gpp0-wakeup) title="GPP0 workaround";;
				*) title="${INSTALL_COMMAND^}";;
			esac
			ui_header "$title"
			printf '\nExecution\n'
			for ((i=0;i<${#UI_STAGE_NAMES[@]};i++)); do
				state="${UI_STAGE_STATES[i]}"
				case "$state" in running) glyph="$UI_GLYPH_RUNNING";; done) glyph="$UI_GLYPH_DONE";; failed) glyph="$UI_GLYPH_FAILED";; warning) glyph='!';; *) glyph="$UI_GLYPH_PENDING";; esac
				printf '  [%s/%s] %s  %s\n' "$((i+1))" "$total" "${UI_STAGE_NAMES[i]}" "$glyph"
			done
			UI_STAGE_RENDERED=1
		else
			printf '  %s [%s/%s] %s\n' "$UI_GLYPH_RUNNING" "$index" "$total" "$label"
		fi
	fi
}
ui_stage_result() {
	local index="$1" state="$2" name
	((index>0 && index<=${#UI_STAGE_STATES[@]})) || return 0
	if [[ "$state" == failed ]]; then ui_transition FAILED || return 1
	elif [[ ( "$state" == skipped || "$state" == running ) && "$UI_MODE" == FAILED ]]; then ui_transition RUNNING || return 1
	fi
	UI_STAGE_STATES[index-1]="$state"
	name="${UI_STAGE_NAMES[index-1]}"
	case "$state" in
		done) ui_success "$name completed";;
		failed) ui_error "$name failed";;
		skipped) ui_add_event skip "$name skipped";;
		running) ui_step "$name retrying";;
	esac
}

ui_tick() { :; }
