#!/usr/bin/env bash

run_stage() {
	local name="$1" status=0 attempt=0 tee_pid=0 fifo=""
	shift
	INSTALL_STAGE_INDEX=$((INSTALL_STAGE_INDEX+1))
	ui_stage "$INSTALL_STAGE_INDEX" "$INSTALL_STAGE_TOTAL" "$name"
	local stage_log
	stage_log="$(mktemp "${TMPDIR:-/tmp}/dotfiles-stage.XXXXXX")" || return 1
	while :; do
		: >"$stage_log"
		if [[ -n "${INSTALL_RUN_LOG:-}" ]]; then
			printf '\n===== %s (attempt %s) =====\n' "$name" "$((attempt+1))" >>"$INSTALL_RUN_LOG"
			fifo="$stage_log.fifo"
			mkfifo "$fifo" || { rm -f -- "$stage_log"; return 1; }
			if ((UI_VERBOSE)); then
				tee -a "$INSTALL_RUN_LOG" <"$fifo" | tee "$stage_log" &
			else
				tee -a "$INSTALL_RUN_LOG" <"$fifo" >"$stage_log" &
			fi
			tee_pid=$!
			if "$@" >"$fifo" 2>&1; then status=0; else status=$?; fi
			wait "$tee_pid" || true
			tee_pid=0
			rm -f -- "$fifo"
		else
			if "$@" >"$stage_log" 2>&1; then status=0; else status=$?; fi
		fi
		if ((UI_VERBOSE)) && [[ -z "${INSTALL_RUN_LOG:-}" && -s "$stage_log" ]]; then cat "$stage_log"; fi
		if ((status==0)); then
			INSTALL_COMPLETED+=("$name")
			ui_stage_result "$INSTALL_STAGE_INDEX" done
			ui_success "$name completed"
			rm -f -- "$stage_log"
			return 0
		fi

		INSTALL_FAILURE_LOG="${INSTALL_RUN_LOG:-$stage_log}"
		ui_stage_result "$INSTALL_STAGE_INDEX" failed
		ui_error "$name failed (exit $status)"
		if [[ -s "$stage_log" ]]; then
			ui_info "Last error details:"
			tail -n 8 "$stage_log" >&2
		fi
		if ((!UI_INTERACTIVE)); then INSTALL_FAILED+=("$name"); rm -f -- "$stage_log"; return "$status"; fi

		local choice
		printf '\nStage %s failed. Log: %s\n\n  1 Retry failed step\n  2 Skip this step and continue\n  3 Show last 30 log lines\n  4 Open full log in pager\n  5 Abort\n\n  → ' "$name" "$INSTALL_FAILURE_LOG" >/dev/tty
		IFS= read -r choice </dev/tty || choice=5
		case "$choice" in
			1) attempt=$((attempt+1)); ui_stage_result "$INSTALL_STAGE_INDEX" running; continue;;
			2)
				INSTALL_SKIPPED+=("$name")
				ui_stage_result "$INSTALL_STAGE_INDEX" skipped
				ui_warn "$name skipped after failure"
				rm -f -- "$stage_log"
				return 0;;
			3) tail -n 30 "$INSTALL_RUN_LOG" 2>/dev/null | less -R 2>/dev/null || tail -n 30 "$stage_log";;
			4) ${PAGER:-less} "$INSTALL_RUN_LOG" 2>/dev/null || cat "$stage_log";;
			*) INSTALL_FAILED+=("$name"); rm -f -- "$stage_log"; INSTALL_CANCELLED=1; return "$status";;
		esac
	done
}
