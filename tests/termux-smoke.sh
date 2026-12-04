#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ROOT="$ROOT"
source "$ROOT/utils/common"
source "$ROOT/utils/packages"
source "$ROOT/utils/installs"

export TERMUX_VERSION="test-termux"
export PREFIX="/data/data/com.termux/files/usr"
OSTYPE="linux-android"
detect_platform
[[ "$PLATFORM" == "termux" ]] || {
	printf 'FAIL Termux platform detection: %s\n' "$PLATFORM" >&2
	exit 1
}

PKG_CALLS=()
pkg() {
	PKG_CALLS+=("$*")
	case "${MOCK_PKG_FAILURE:-}" in
		update) [[ "$1" != "update" ]] ;;
		upgrade) [[ "$1" != "upgrade" ]] ;;
		install) [[ "$1" != "install" ]] ;;
		*) return 0 ;;
	esac
}

install_tools
[[ "${PKG_CALLS[0]}" == "update" ]] || { echo "FAIL pkg update invocation"; exit 1; }
[[ "${PKG_CALLS[1]}" == "upgrade -y" ]] || { echo "FAIL pkg upgrade invocation"; exit 1; }
[[ "${PKG_CALLS[2]}" == install\ -y\ * ]] || { echo "FAIL pkg install invocation"; exit 1; }

PKG_CALLS=()
MOCK_PKG_FAILURE=upgrade
if install_tools >/dev/null 2>&1; then
	echo "FAIL Termux upgrade errors must propagate" >&2
	exit 1
fi

echo "PASS Termux detection and pkg command flow"
echo "PASS Termux package-manager failures propagate"
