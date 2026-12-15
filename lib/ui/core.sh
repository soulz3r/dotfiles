#!/usr/bin/env bash
# MinMax Phosphor installer UI. Bash-only for bootstrap portability.
UI_INTERACTIVE=0 UI_OUTPUT_FD=1 UI_COLUMNS=80 UI_LINES=24
UI_SECTION="Preparing installer" UI_PLATFORM="unknown" UI_STAGE_TOTAL=0
UI_LOG_FILE="" UI_ASKPASS_HELPER="" UI_PAUSE_FILE="" UI_SAVED_STTY=""
UI_SHUTDOWN_DONE=0 UI_SPINNER_FRAME=0 UI_PROGRESS_FRAME=0 UI_SCREEN_INITIALIZED=0
UI_RAW_INPUT_ACTIVE=0 UI_PENDING_SIGNAL_STATUS=""
UI_STAGE_NAMES=() UI_STAGE_STATES=() UI_EVENTS=() UI_LOGS=() UI_META=()
UI_MENU_LABELS=() UI_MENU_VALUES=() UI_MENU_RESULT=""
MINMAX_RESET="" MINMAX_BRIGHT="" MINMAX_MID="" MINMAX_FG="" MINMAX_DIM=""
MINMAX_AMBER="" MINMAX_RED="" MINMAX_CYAN="" MINMAX_VIOLET=""

ui_init() {
	UI_OUTPUT_FD=1 UI_INTERACTIVE=0
	if [[ -t 1 && -t 0 && -r /dev/tty && "${TERM:-dumb}" != dumb ]]; then
		exec 3>&1; UI_OUTPUT_FD=3; UI_INTERACTIVE=1
		if [[ -z "${NO_COLOR:-}" ]]; then
			MINMAX_RESET=$'\033[0m'; MINMAX_BRIGHT=$'\033[38;2;215;233;195m'
			MINMAX_MID=$'\033[38;2;145;223;121m'; MINMAX_FG=$'\033[38;2;184;228;155m'
			MINMAX_DIM=$'\033[38;2;120;155;120m'; MINMAX_AMBER=$'\033[38;2;242;173;114m'
			MINMAX_RED=$'\033[38;2;229;141;145m'; MINMAX_CYAN=$'\033[38;2;131;217;208m'
			MINMAX_VIOLET=$'\033[38;2;189;167;242m'
		fi
		UI_SAVED_STTY="$(stty -g </dev/tty 2>/dev/null || true)"
		printf '\033[?1049h\033[?25l\033[2J\033[H' >&3
	fi
	if ((UI_INTERACTIVE)); then
		UI_LOG_FILE="$(mktemp "${TMPDIR:-/tmp}/minmax-installer.XXXXXX")" || { ui_shutdown; return 0; }
		UI_PAUSE_FILE="$UI_LOG_FILE.pause"; UI_ASKPASS_HELPER="$UI_LOG_FILE.askpass"
		cat >"$UI_ASKPASS_HELPER" <<'ASKPASS_EOF'
#!/usr/bin/env bash
prompt="${1:-Administrator password}"
exec 4<>/dev/tty || exit 1
pause_file="${UI_PAUSE_FILE:-}"
saved_stty="$(stty -g <&4 2>/dev/null || true)"
password=""
[[ -n "$pause_file" ]] && : >"$pause_file"
cleanup() {
	[[ -n "$saved_stty" ]] && stty "$saved_stty" <&4 2>/dev/null || true
	printf '\033[?25l\033[0m' >&4
	if [[ -n "${modal_top:-}" ]]; then
		for ((row=0; row<9; row++)); do printf '\033[%s;1H\033[2K' "$((modal_top+row))" >&4; done
	fi
	[[ -n "$pause_file" ]] && rm -f -- "$pause_file"
	exec 4>&-
}
trap cleanup EXIT
trap 'exit 129' HUP; trap 'exit 130' INT; trap 'exit 143' TERM
stty -echo -icanon min 1 time 0 <&4 2>/dev/null || exit 1
read -r rows cols <<<"$(stty size <&4 2>/dev/null || echo '24 80')"
[[ "$rows" =~ ^[0-9]+$ ]] || rows=24
[[ "$cols" =~ ^[0-9]+$ ]] || cols=80
((cols>68)) && width=64 || width=$((cols-4))
((width<24)) && width=24
inner=$((width-2)); left=$(((cols-width)/2+1)); modal_top=$(((rows-9)/2+1))
((modal_top<1)) && modal_top=1
printf -v edge '%*s' "$inner" ''; edge="${edge// /─}"
field_width=$((inner-6)); ((field_width<8)) && field_width=8
printf -v field_edge '%*s' "$((field_width+2))" ''; field_edge="${field_edge// /─}"
field_spaces="$(printf '%*s' "$field_width" '')"
draw() { printf '\033[%s;%sH\033[2K%s' "$1" "$left" "$2" >&4; }
printf '\033[?25h' >&4
draw "$modal_top" "╭${edge}╮"
heading=" AUTHENTICATION REQUIRED"; heading="${heading:0:inner}"
printf -v padded '%-*s' "$inner" "$heading"
draw "$((modal_top+1))" "│${padded}│"
label="  $prompt"; (("${#label}">inner)) && label="${label:0:inner}"
printf -v padded '%-*s' "$inner" "$label"; draw "$((modal_top+2))" "│${padded}│"
draw "$((modal_top+3))" "│  ┌${field_edge}┐│"
draw "$((modal_top+4))" "│  │${field_spaces}│  │"
draw "$((modal_top+5))" "│  └${field_edge}┘│"
hint='  Enter to submit  ·  Esc to cancel'; hint="${hint:0:inner}"
printf -v padded '%-*s' "$inner" "$hint"
draw "$((modal_top+6))" "│${padded}│"; draw "$((modal_top+7))" "╰${edge}╯"
field_row=$((modal_top+4)); field_col=$((left+4))
printf '\033[%s;%sH' "$field_row" "$field_col" >&4
while :; do
	char=""; IFS= read -r -N 1 -u 4 char || exit 1
	case "$char" in
		$'\n'|$'\r') break ;;
		$'\x7f'|$'\x08') if ((${#password}>0)); then password="${password%?}"; printf '\b \b' >&4; fi ;;
		$'\x1b') exit 1 ;;
		*) if ((${#password}<96)); then password+="$char"; printf '*' >&4; fi ;;
	esac
done
stty "$saved_stty" <&4 2>/dev/null || true
printf '\033[?25l' >&4
printf '%s\n' "$password"; unset password
ASKPASS_EOF
		chmod 700 "$UI_ASKPASS_HELPER"
		export UI_PAUSE_FILE SUDO_ASKPASS="$UI_ASKPASS_HELPER"
	fi
	ui_refresh_size
}

ui_refresh_size() {
	local size rows columns
	UI_COLUMNS="${COLUMNS:-80}"; UI_LINES="${LINES:-24}"
	if ((UI_INTERACTIVE)); then
		size="$(stty size </dev/tty 2>/dev/null || true)"
		if [[ "$size" =~ ^([0-9]+)[[:space:]]+([0-9]+)$ ]]; then
			rows="${BASH_REMATCH[1]}"; columns="${BASH_REMATCH[2]}"
			((rows>0)) && UI_LINES="$rows"; ((columns>0)) && UI_COLUMNS="$columns"
		fi
	fi
	[[ "$UI_COLUMNS" =~ ^[0-9]+$ ]] || UI_COLUMNS=80
	[[ "$UI_LINES" =~ ^[0-9]+$ ]] || UI_LINES=24
	((UI_COLUMNS<20)) && UI_COLUMNS=20; ((UI_LINES<12)) && UI_LINES=12
	return 0
}

ui_shutdown() {
	((UI_SHUTDOWN_DONE)) && return 0
	UI_SHUTDOWN_DONE=1
	if [[ -n "$UI_SAVED_STTY" && -r /dev/tty ]]; then
		local restored_stty=""
		stty "$UI_SAVED_STTY" </dev/tty 2>/dev/null || true
		restored_stty="$(stty -g </dev/tty 2>/dev/null || true)"
		# If the shell's interrupted read left canonical/echo flags altered,
		# restore only the two modes this UI explicitly disabled.
		if [[ "$restored_stty" != "$UI_SAVED_STTY" ]]; then
			stty echo icanon </dev/tty 2>/dev/null || true
		fi
		UI_SAVED_STTY=""
	fi
	if ((UI_INTERACTIVE)); then
		printf '\033[0m\033[?25h\033[?1049l' >&"$UI_OUTPUT_FD"
	fi
	[[ -n "$UI_ASKPASS_HELPER" ]] && rm -f -- "$UI_ASKPASS_HELPER"
	[[ -n "$UI_PAUSE_FILE" ]] && rm -f -- "$UI_PAUSE_FILE"
	[[ -n "$UI_LOG_FILE" ]] && rm -f -- "$UI_LOG_FILE"
	if ((UI_OUTPUT_FD==3)); then exec 3>&-; UI_OUTPUT_FD=1; fi
}
