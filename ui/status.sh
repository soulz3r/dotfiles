#!/usr/bin/env bash
ui_begin() { UI_PLATFORM="${1:-unknown}"; }
ui_banner() { :; }
ui_heading() { UI_SECTION="$*"; ((UI_QUIET)) || printf '\n%s\n' "$*"; }
ui_rule() { ((UI_QUIET)) || printf '%s\n' '------------------------------------------------------------'; }
ui_kv() { local key="$1"; shift; ((UI_QUIET)) || printf '  %-16s %s\n' "$key" "$*"; }
ui_note() { ((UI_QUIET)) || printf '  %s %s\n' "$UI_GLYPH_BULLET" "$*"; }
ui_divider() { ((UI_QUIET)) || printf '\n'; }
ui_add_event() {
	local kind="$1"; shift; local message="$*" symbol
	case "$kind" in done) symbol="$UI_GLYPH_DONE";; warn) symbol='!';; error) symbol="$UI_GLYPH_FAILED";; step|running) symbol="$UI_GLYPH_RUNNING";; skip|output) symbol="$UI_GLYPH_PENDING";; info) case "$message" in *[Aa]lready*) symbol="$UI_GLYPH_DONE";; *) symbol="$UI_GLYPH_PENDING";; esac;; *) symbol="$UI_GLYPH_PENDING";; esac
	message="${message//$'\n'/ }"
	UI_EVENTS+=("$symbol $message")
	case "$kind" in warn|error) UI_LOGS+=("$symbol $message");; esac
	if [[ -n "${INSTALL_RUN_LOG:-}" ]]; then
		printf '[%s] %-5s %s\n' "$(date '+%H:%M:%S')" "$kind" "$message" >>"$INSTALL_RUN_LOG"
	fi
	if ((UI_INTERACTIVE)) && [[ -w /dev/tty ]]; then
		case "$kind" in
			error) printf '  %s %s\n' "$symbol" "$message" >/dev/tty;;
			warn|done|skip) ((UI_QUIET)) || printf '  %s %s\n' "$symbol" "$message" >/dev/tty;;
			info)
				if ((!UI_QUIET)); then
				case "$message" in
					*[Aa]lready*|*[Ss]kipped*|*[Ss]kipping*) printf '  %s %s\n' "$symbol" "$message" >/dev/tty;;
				esac
				fi
				;;
			step|running) ((!UI_QUIET)) && printf '  %s %s\n' "$symbol" "$message" >/dev/tty;;
		esac
	else
		case "$kind" in
			error) printf '  %s %s\n' "$symbol" "$message" >&2;;
			warn) ((UI_QUIET)) || printf '  %s %s\n' "$symbol" "$message" >&2;;
			step|running) ((UI_QUIET || !UI_VERBOSE)) || printf '  %s %s\n' "$symbol" "$message";;
			*) ((UI_QUIET)) || printf '  %s %s\n' "$symbol" "$message";;
		esac
	fi
	return 0
}
ui_verbose() { ((UI_VERBOSE)); }
ui_step() { ui_substep "$*" running; }
ui_substep() {
	local label="$1" state="${2:-running}"
	case "$state" in
		running) ui_add_event step "$label";;
		done) ui_success "$label";;
		already) ui_success "$label already installed";;
		skipped) ui_add_event skip "$label skipped";;
		failed) ui_error "$label failed";;
		warning) ui_warn "$label";;
		pending) :;;
		*) ui_error "Unknown substep state: $state"; return 2;;
	esac
}
ui_success() { ui_add_event done "$*"; }
ui_info() { ((UI_QUIET)) || ui_add_event info "$*"; }
ui_warn() { ui_add_event warn "$*"; }
ui_error() { ui_add_event error "$*"; }
ui_privilege_notice() {
	local message="The next step requires administrator privileges. You may be prompted for your password."
	if ((UI_INTERACTIVE)) && [[ -w /dev/tty ]]; then
		printf '%s\n' "$message" >/dev/tty
	else
		ui_info "$message"
	fi
}
ui_log() { ((UI_VERBOSE)) && printf '    %s\n' "$*"; :; }
