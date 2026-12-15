#!/usr/bin/env bash

run_stage() {
	local name="$1" status=0 line
	shift
	INSTALL_STAGE_INDEX=$((INSTALL_STAGE_INDEX + 1))
	ui_stage "$INSTALL_STAGE_INDEX" "$INSTALL_STAGE_TOTAL" "$name"
	if [[ -n "$INSTALL_RUN_LOG" ]]; then printf '\n===== %s =====\n' "$name" >>"$INSTALL_RUN_LOG"; fi
	if ((UI_INTERACTIVE)); then
		: >"$UI_LOG_FILE"
		"$@" >"$UI_LOG_FILE" 2>&1 &
		local stage_pid=$! log_lines=0 current_lines=0
		while jobs -pr | grep -qx "$stage_pid"; do
			# The authentication modal temporarily owns the terminal.
			if [[ -n "$UI_PAUSE_FILE" && -e "$UI_PAUSE_FILE" ]]; then sleep 0.10; continue; fi
			current_lines="$(wc -l <"$UI_LOG_FILE" | tr -d '[:space:]')"
			if [[ "$current_lines" =~ ^[0-9]+$ ]] && ((current_lines > log_lines)); then
				while IFS= read -r line || [[ -n "$line" ]]; do
					ui_log "$line"
				done < <(sed -n "$((log_lines + 1)),${current_lines}p" "$UI_LOG_FILE")
				log_lines="$current_lines"
			fi
			ui_tick
			sleep 0.15
		done
		if wait "$stage_pid"; then status=0; else status=$?; fi
		current_lines="$(wc -l <"$UI_LOG_FILE" | tr -d '[:space:]')"
		if [[ "$current_lines" =~ ^[0-9]+$ ]] && ((current_lines > log_lines)); then
			while IFS= read -r line || [[ -n "$line" ]]; do
				ui_log "$line"
			done < <(sed -n "$((log_lines + 1)),${current_lines}p" "$UI_LOG_FILE")
		fi
		[[ -z "$INSTALL_RUN_LOG" ]] || cat "$UI_LOG_FILE" >>"$INSTALL_RUN_LOG"
	else
		if [[ -n "$INSTALL_RUN_LOG" ]]; then
			if "$@" 2>&1 | tee -a "$INSTALL_RUN_LOG"; then status=0
			else local -a pipeline_status=("${PIPESTATUS[@]}"); status="${pipeline_status[0]}"; fi
		elif "$@"; then status=0; else status=$?; fi
	fi
	if ((status == 0)); then
		INSTALL_COMPLETED+=("$name")
		ui_stage_result "$INSTALL_STAGE_INDEX" done
		ui_success "$name completed"
		return 0
	fi
	INSTALL_FAILED+=("$name")
	ui_stage_result "$INSTALL_STAGE_INDEX" failed
	ui_error "$name failed (exit ${status})"
	if ((UI_INTERACTIVE)) && [[ -s "$UI_LOG_FILE" ]]; then
		if [[ -z "$INSTALL_FAILURE_LOG" ]]; then
			local state_home="${XDG_STATE_HOME:-$HOME/.local/state}"
			[[ "$state_home" == /* ]] || state_home="$HOME/.local/state"
			local log_dir="$state_home/dotfiles/logs"
			if mkdir -p -- "$log_dir"; then
				INSTALL_FAILURE_LOG="$(mktemp "$log_dir/install-$(date +%Y%m%d-%H%M%S).XXXXXX" 2>/dev/null || true)"
			fi
		fi
		if [[ -n "$INSTALL_FAILURE_LOG" ]]; then
			{
				printf '\n===== %s (exit %s) =====\n' "$name" "$status"
				cat "$UI_LOG_FILE"
			} >> "$INSTALL_FAILURE_LOG"
			ui_info "Complete stage output saved to: $INSTALL_FAILURE_LOG"
		fi
		ui_info "Last installer output lines:"
		while IFS= read -r line; do ui_log "$line"; done < <(tail -n 12 "$UI_LOG_FILE")
	fi
	return 1
}
