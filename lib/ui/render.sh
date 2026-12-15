#!/usr/bin/env bash

ui_emit() { printf '%b' "$*" >&"$UI_OUTPUT_FD"; }

ui_put() {
	local row="$1" value="$2" color="${3:-}" width padding
	width=$((UI_COLUMNS-2)); ((width<1)) && width=1
	((${#value}>width)) && value="${value:0:width}"
	padding=$(((UI_COLUMNS-${#value})/2)); ((padding<0)) && padding=0
	printf '\033[%s;1H\033[2K%*s%b%s%b' "$row" "$padding" "" "$color" "$value" "$MINMAX_RESET" >&"$UI_OUTPUT_FD"
}

ui_draw_panel_line() {
	local row="$1" col="$2" width="$3" value="$4" color="${5:-}" inner
	inner=$((width-4)); ((inner<1)) && inner=1
	(("${#value}">inner)) && value="${value:0:inner}"
	printf '\033[%s;%sH\033[2K│ %b%-*s%b │' "$row" "$col" "$color" "$inner" "$value" "$MINMAX_RESET" >&"$UI_OUTPUT_FD"
}

ui_render() {
	((UI_INTERACTIVE)) || return 0
	ui_refresh_size
	local i done_count=0 failed_count=0 running_count=0 processed=0 percent=0
	local bar_width filled bar="" activity_top activity_rows start row message moving=0 remaining=0
	local stage_rows stage_start
	local -a summary=()
	for ((i=0;i<${#UI_STAGE_NAMES[@]};i++)); do
		case "${UI_STAGE_STATES[i]}" in
			done) done_count=$((done_count+1)); processed=$((processed+1)); summary+=("✓  ${UI_STAGE_NAMES[i]}") ;;
			running) running_count=$((running_count+1)); summary+=("●  ${UI_STAGE_NAMES[i]}") ;;
			failed) failed_count=$((failed_count+1)); processed=$((processed+1)); summary+=("✗  ${UI_STAGE_NAMES[i]}") ;;
			skipped) processed=$((processed+1)); summary+=("·  ${UI_STAGE_NAMES[i]}") ;;
			*) summary+=("○  ${UI_STAGE_NAMES[i]}") ;;
		esac
	done
	((UI_STAGE_TOTAL>0)) && percent=$((processed*100/UI_STAGE_TOTAL))
	bar_width=$((UI_COLUMNS-22)); ((bar_width>56)) && bar_width=56; ((bar_width<8)) && bar_width=8
	filled=$((percent*bar_width/100))
	remaining=$((bar_width-filled))
	if ((running_count>0 && remaining>0)); then
		if ((remaining>3)); then moving=$((filled + UI_PROGRESS_FRAME % (remaining-2)))
		else moving=$filled; fi
	fi
	for ((i=0;i<bar_width;i++)); do
		if ((i<filled)); then bar+="━"
		elif ((running_count>0 && i>=moving && i<moving+3)); then bar+="▰"
		else bar+="─"; fi
	done
	local -a spinner=('◐' '◓' '◑' '◒')

	if ((UI_LINES<18)); then
		ui_put 1 "MINMAX  /  DOTFILES" "$MINMAX_BRIGHT"
		ui_put 2 "$UI_SECTION" "$MINMAX_CYAN"
		ui_put 3 "[$bar]  $percent%" "$MINMAX_MID"
		ui_put 4 "$processed/$UI_STAGE_TOTAL stages  ·  $failed_count failed" "$MINMAX_DIM"
		ui_put 6 "STAGES" "$MINMAX_BRIGHT"
		stage_rows=2; stage_start=7; activity_top=9
	else
		ui_put 1 "MINMAX  /  DOTFILES" "$MINMAX_BRIGHT"
		ui_put 2 "Cross-platform installer  ·  $UI_PLATFORM" "$MINMAX_DIM"
		ui_put 4 "${spinner[UI_SPINNER_FRAME%4]}  $UI_SECTION" "$MINMAX_CYAN"
		ui_put 6 "[$bar]  $percent%" "$MINMAX_MID"
		ui_put 7 "$processed/$UI_STAGE_TOTAL stages complete  ·  $running_count running  ·  $failed_count failed" "$MINMAX_DIM"
		ui_put 9 "STAGES" "$MINMAX_BRIGHT"
		stage_start=10
		if ((UI_LINES<22)); then stage_rows=2; activity_top=13
		else stage_rows=4; activity_top=15; fi
	fi

	for ((i=0;i<stage_rows;i++)); do
		if ((i<${#summary[@]})); then
			case "${UI_STAGE_STATES[i]}" in done) message="$MINMAX_FG";; running) message="$MINMAX_CYAN";; failed) message="$MINMAX_RED";; *) message="$MINMAX_DIM";; esac
			ui_put "$((stage_start+i))" "${summary[i]}" "$message"
		else ui_put "$((stage_start+i))" ""; fi
	done
	activity_rows=$((UI_LINES-activity_top-1)); ((activity_rows<1)) && activity_rows=1
	if ((UI_COLUMNS>=64)); then
		local panel_width=$(((UI_COLUMNS-2)/2)) right_col=$((((UI_COLUMNS-2)/2)+3)) panel_inner panel_edge
		panel_inner=$((panel_width-2)); printf -v panel_edge '%*s' "$panel_inner" ''; panel_edge="${panel_edge// /─}"
		printf '\033[%s;1H\033[2K╭%s╮' "$activity_top" "$panel_edge" >&"$UI_OUTPUT_FD"
		printf '\033[%s;%sH\033[2K╭%s╮' "$activity_top" "$right_col" "$panel_edge" >&"$UI_OUTPUT_FD"
		printf '\033[%s;1H\033[2K│%-*s│' "$((activity_top+1))" "$panel_inner" " ACTIVITY" >&"$UI_OUTPUT_FD"
		printf '\033[%s;%sH\033[2K│%-*s│' "$((activity_top+1))" "$right_col" "$panel_inner" " LOGS" >&"$UI_OUTPUT_FD"
		local panel_rows=$((activity_rows-2)) event_start log_start
		event_start=$(("${#UI_EVENTS[@]}"-panel_rows)); ((event_start<0)) && event_start=0
		log_start=$(("${#UI_LOGS[@]}"-panel_rows)); ((log_start<0)) && log_start=0
		for ((row=0;row<panel_rows;row++)); do
			i=$((event_start+row))
			if ((i<${#UI_EVENTS[@]})); then message="${UI_EVENTS[i]}"; else message=""; fi
			ui_draw_panel_line "$((activity_top+2+row))" 1 "$panel_width" "$message" "$MINMAX_DIM"
			i=$((log_start+row))
			if ((i<${#UI_LOGS[@]})); then message="${UI_LOGS[i]}"; else message=""; fi
			case "$message" in *ERROR*|*error*|*failed*|*FAILED*|*FATAL*) value="$MINMAX_RED";; *WARN*|*warning*|*Warning*) value="$MINMAX_AMBER";; *) value="$MINMAX_DIM";; esac
			ui_draw_panel_line "$((activity_top+2+row))" "$right_col" "$((UI_COLUMNS-right_col+1))" "$message" "$value"
		done
		printf '\033[%s;1H\033[2K╰%s╯' "$((UI_LINES-1))" "$panel_edge" >&"$UI_OUTPUT_FD"
		printf '\033[%s;%sH\033[2K╰%s╯' "$((UI_LINES-1))" "$right_col" "$panel_edge" >&"$UI_OUTPUT_FD"
	else
		ui_put "$activity_top" "ACTIVITY" "$MINMAX_BRIGHT"
		activity_rows=$((activity_rows/2)); ((activity_rows<1)) && activity_rows=1
		start=$(("${#UI_EVENTS[@]}"-activity_rows)); ((start<0)) && start=0
		for ((row=0;row<activity_rows;row++)); do i=$((start+row)); if ((i<${#UI_EVENTS[@]})); then ui_put "$((activity_top+row+1))" "${UI_EVENTS[i]}" "$MINMAX_DIM"; else ui_put "$((activity_top+row+1))" ""; fi; done
		ui_put "$((activity_top+activity_rows+1))" "LOGS" "$MINMAX_BRIGHT"
		start=$(("${#UI_LOGS[@]}"-activity_rows)); ((start<0)) && start=0
		for ((row=0;row<activity_rows;row++)); do i=$((start+row)); if ((i<${#UI_LOGS[@]})); then ui_put "$((activity_top+activity_rows+2+row))" "${UI_LOGS[i]}" "$MINMAX_DIM"; else ui_put "$((activity_top+activity_rows+2+row))" ""; fi; done
	fi
	UI_SCREEN_INITIALIZED=1
}

ui_render_menu() {
	local selected="$1" i value visible start_index top menu_height
	visible=$((UI_LINES-6)); ((visible>8)) && visible=8; ((visible<4)) && visible=4
	((visible>${#UI_MENU_LABELS[@]})) && visible="${#UI_MENU_LABELS[@]}"
	start_index=$((selected-visible/2)); ((start_index<0)) && start_index=0
	((start_index+visible>${#UI_MENU_LABELS[@]})) && start_index=$(("${#UI_MENU_LABELS[@]}"-visible))
	menu_height=$((visible+6)); top=$(((UI_LINES-menu_height)/2)); ((top<1)) && top=1
	ui_put "$top" "MINMAX  /  DOTFILES" "$MINMAX_BRIGHT"
	ui_put "$((top+1))" "Choose what the installer should do" "$MINMAX_DIM"
	for ((i=0;i<visible;i++)); do
		local item=$((start_index+i))
		if ((item==selected)); then value="›  ${UI_MENU_LABELS[item]}"; ui_put "$((top+3+i))" "$value" "$MINMAX_BRIGHT"
		else value="   ${UI_MENU_LABELS[item]}"; ui_put "$((top+3+i))" "$value" "$MINMAX_FG"; fi
	done
	ui_put "$((top+menu_height-2))" "↑ / ↓ or j / k to navigate" "$MINMAX_DIM"
	ui_put "$((top+menu_height-1))" "Enter to select  ·  q or Esc to exit" "$MINMAX_DIM"
}
