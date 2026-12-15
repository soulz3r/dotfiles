#!/usr/bin/env bash

ui_add_event() {
	local kind="$1"; shift; local message="$*" symbol
	case "$kind" in done) symbol="✓";; warn) symbol="!";; error) symbol="✗";; step) symbol="◇";; output) symbol="›";; skip) symbol="·";; *) symbol="·";; esac
	message="${message//$'\n'/ }"
	UI_EVENTS+=("$symbol  $message")
	(("${#UI_EVENTS[@]}" > 200)) && UI_EVENTS=("${UI_EVENTS[@]: -200}")
	if [[ "$kind" == warn || "$kind" == error ]]; then
		UI_LOGS+=("$symbol  $message")
		(("${#UI_LOGS[@]}" > 300)) && UI_LOGS=("${UI_LOGS[@]: -300}")
	fi
	if ((UI_INTERACTIVE)); then ui_render
	else case "$kind" in
		done) printf '  ✓ %s\n' "$message" >&"$UI_OUTPUT_FD" ;;
		warn) printf '  ! %s\n' "$message" >&2 ;;
		error) printf '  ✗ %s\n' "$message" >&2 ;;
		step) printf '  ◇ %s\n' "$message" >&"$UI_OUTPUT_FD" ;;
		output) printf '    %s\n' "$message" >&"$UI_OUTPUT_FD" ;;
		*) printf '  · %s\n' "$message" >&"$UI_OUTPUT_FD" ;;
	esac; fi
}

ui_begin() { UI_PLATFORM="${1:-${PLATFORM:-unknown}}"; UI_SECTION="Starting installation"; }

ui_banner() {
	if ((UI_INTERACTIVE)); then ui_render; return; fi
	ui_refresh_size; printf '%*sMINMAX  /  DOTFILES\n' "$(((UI_COLUMNS-20)/2))" ""
	printf '%*sCross-platform environment installer\n\n' "$(((UI_COLUMNS-38)/2))" ""
}

ui_heading() { UI_SECTION="$*"; if ((UI_INTERACTIVE)); then ui_render; else printf '\n%s\n' "$*"; fi; }

ui_rule() { ((UI_INTERACTIVE)) || printf '%s\n' '────────────────────────────────────────────────────────────'; }

ui_stage_plan() { UI_STAGE_TOTAL="$#"; UI_STAGE_NAMES=("$@"); UI_STAGE_STATES=(); local n; for n in "$@"; do UI_STAGE_STATES+=(pending); done; ui_render; }

ui_stage() {
	local index="$1" total="$2" label="$3"; UI_STAGE_TOTAL="$total"
	while (("${#UI_STAGE_NAMES[@]}"<index)); do UI_STAGE_NAMES+=("Stage $(("${#UI_STAGE_NAMES[@]}"+1))"); UI_STAGE_STATES+=(pending); done
	UI_STAGE_NAMES[index-1]="$label"; UI_STAGE_STATES[index-1]=running; UI_SECTION="$label"
	if ((UI_INTERACTIVE)); then ui_render; else printf '\n[%02d/%02d] %s\n' "$index" "$total" "$label" >&"$UI_OUTPUT_FD"; fi
}

ui_stage_result() { local index="$1" state="$2"; if ((index>0 && index<=${#UI_STAGE_STATES[@]})); then UI_STAGE_STATES[index-1]="$state"; fi; ui_render; }

ui_tick() { UI_SPINNER_FRAME=$(((UI_SPINNER_FRAME+1)%4)); UI_PROGRESS_FRAME=$((UI_PROGRESS_FRAME+1)); ui_render; }

ui_step() { ui_add_event step "$*"; }

ui_success() { ui_add_event done "$*"; }

ui_info() { ui_add_event info "$*"; }

ui_warn() { ui_add_event warn "$*"; }

ui_error() { ui_add_event error "$*"; }

ui_log() {
	local message="$*"
	message="${message//$'\\n'/ }"
	UI_LOGS+=("$message")
	(( ${#UI_LOGS[@]} > 300 )) && UI_LOGS=("${UI_LOGS[@]: -300}")
	if ((UI_INTERACTIVE)); then ui_render
	else printf '    %s\n' "$message" >&"$UI_OUTPUT_FD"; fi
}

ui_kv() {
	local key="$1"; shift; local value="$*"; UI_META+=("$key: $value")
	(("${#UI_META[@]}">12)) && UI_META=("${UI_META[@]: -12}")
	if ((UI_INTERACTIVE)); then ui_add_event info "$key: $value"; else printf '  %-16s %s\n' "$key" "$value" >&"$UI_OUTPUT_FD"; fi
}

ui_divider() { ((UI_INTERACTIVE)) || printf '%s\n' '  ·  ·  ·  ·  ·  ·  ·  ·  ·  ·  ·  ·  ·'; }
