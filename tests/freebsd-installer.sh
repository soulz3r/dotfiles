#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ROOT="$ROOT"
source "$ROOT/utils/common"
source "$ROOT/utils/packages"
source "$ROOT/utils/installs"

ui_heading() { :; }
ui_step() { :; }
ui_success() { :; }
ui_info() { :; }
ui_warn() { :; }
ui_error() { :; }
run_privileged() {
	if [[ "$1" == "sh" ]]; then
		printf '%s\n' "$MOCK_PLAN"
		return 0
	fi
	"$@"
}
pkg() {
	case "$1" in
		update) return 0 ;;
		info)
			[[ "${MOCK_INSTALLED:-}" == "$3" ]]
			;;
		search)
			[[ "${MOCK_MISSING:-}" == "$6" ]] && return 0
			printf '%s-1.0\n' "$6"
			;;
		install) MOCK_INSTALL_ARGS="$*"; return 0 ;;
		*) return 1 ;;
	esac
}
install_maple_font_freebsd() { return 0; }

PLATFORM="freebsd"
FREEBSD_PACKAGES=(git kitty)
MOCK_INSTALL_ARGS=""
MOCK_PLAN=$'OK|git\nOK|kitty'
unset MOCK_MISSING

install_freebsd_packages || {
	echo "FAIL valid FreeBSD package plan was rejected" >&2
	exit 1
}
[[ "$MOCK_INSTALL_ARGS" == "install -U -y git kitty" ]] || {
	echo "FAIL supported packages were not passed to pkg as a single batch: $MOCK_INSTALL_ARGS" >&2
	exit 1
}

FREEBSD_PACKAGES=(git)
MOCK_PLAN="FAIL|git"
if install_freebsd_packages >/dev/null 2>&1; then
	echo "FAIL FreeBSD dependency preflight errors must propagate" >&2
	exit 1
fi

MOCK_PLAN="OK|git"
MOCK_MISSING="git"
if install_freebsd_packages >/dev/null 2>&1; then
	echo "FAIL missing FreeBSD packages must not be reported as success" >&2
	exit 1
fi

FREEBSD_PACKAGES=(git)
unset MOCK_MISSING
MOCK_INSTALLED="git"
MOCK_PLAN=""
MOCK_INSTALL_ARGS=""
install_freebsd_packages || {
	echo "FAIL already-installed FreeBSD packages must be a successful no-op" >&2
	exit 1
}
[[ -z "$MOCK_INSTALL_ARGS" ]] || {
	echo "FAIL already-installed packages must not trigger pkg install" >&2
	exit 1
}
unset MOCK_INSTALLED

echo "PASS FreeBSD package discovery and dependency failure handling"
