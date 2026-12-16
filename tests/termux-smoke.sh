#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_ROOT="$ROOT"
source "$ROOT/utils/common"
source "$ROOT/utils/packages"
source "$ROOT/utils/installs"

# The installer normally loads the shared UI before the package functions.
# Stub its interface so this test remains focused on package dispatch.
ui_heading() { :; }
ui_step() { :; }
ui_success() { :; }
ui_info() { :; }
ui_warn() { :; }
ui_error() { :; }
ui_kv() { :; }
ui_divider() { :; }

# This smoke test covers Termux package dispatch and Zsh linking. Keep the
# upstream Go/CGO build out of the test so results do not depend on the host
# running the test having Termux's compiler toolchain installed.
install_deja() { return 0; }

export TERMUX_VERSION="test-termux"
export PREFIX="/data/data/com.termux/files/usr"
OSTYPE="linux-android"
detect_platform
[[ "$PLATFORM" == "termux" ]] || {
	printf 'FAIL Termux platform detection: %s\n' "$PLATFORM" >&2
	exit 1
}

termux_package_plan_counts() { printf '1 2 3'; }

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
[[ "$INSTALL_PACKAGE_UPDATES" == 2 ]] || { echo "FAIL Termux package updates were not counted"; exit 1; }

PKG_CALLS=()
MOCK_PKG_FAILURE=upgrade
INSTALL_PACKAGE_UPDATES=99
if install_tools >/dev/null 2>&1; then
	echo "FAIL Termux upgrade errors must propagate" >&2
	exit 1
fi
[[ "$INSTALL_PACKAGE_UPDATES" == 0 ]] || { echo "FAIL failed upgrade was reported as successful"; exit 1; }

echo "PASS Termux detection and pkg command flow"
echo "PASS Termux package-manager failures propagate"

# Verify the package plan distinguishes current, upgradeable, and missing packages.
source "$ROOT/lib/installer/report.sh"
TERMUX_PACKAGES=(current outdated missing)
dpkg-query() {
	case "${3:-}" in
		current|outdated) printf 'install ok installed';;
		*) return 1;;
	esac
}
apt-cache() {
	case "${2:-}" in
		current) printf 'Installed: 1.0\nCandidate: 1.0\n';;
		outdated) printf 'Installed: 1.0\nCandidate: 1.1\n';;
		*) return 1;;
	esac
}
dpkg() { [[ "$1" == --compare-versions && "$2" == 1.1 && "$3" == gt && "$4" == 1.0 ]]; }
[[ "$(termux_package_plan_counts)" == "1 1 1" ]] || {
	echo "FAIL Termux package state classification" >&2
	exit 1
}
echo "PASS Termux current, upgradeable, and missing package classification"

TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEST_ROOT"' EXIT
export HOME="$TEST_ROOT/home"
export PREFIX="$TEST_ROOT/prefix"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_STATE_HOME="$HOME/.local/state"
export CHSH_LOG="$TEST_ROOT/chsh.log"
TEST_BIN="$TEST_ROOT/bin"
mkdir -p "$HOME" "$PREFIX/bin" "$TEST_BIN"
: > "$PREFIX/bin/zsh"
chmod +x "$PREFIX/bin/zsh"

cat > "$TEST_BIN/chsh" <<'MOCK_CHSH'
#!/usr/bin/env bash
set -e
[[ "$1" == "-s" && "$2" == "zsh" ]]
mkdir -p "$HOME/.termux"
ln -sfn "$PREFIX/bin/zsh" "$HOME/.termux/shell"
printf '%s\n' "$*" >> "$CHSH_LOG"
MOCK_CHSH
chmod +x "$TEST_BIN/chsh"
export PATH="$TEST_BIN:$PATH"

source "$ROOT/utils/symlinks"
link_zsh

# Link both MinMax ports: terminal ANSI colors and the Termux Launcher UI.
MINMAX_NVIM_DIR="$TEST_ROOT/minmax.nvim"
mkdir -p "$MINMAX_NVIM_DIR/.git" "$MINMAX_NVIM_DIR/ports/termux"
printf '%s\n' 'background=#151822' > "$MINMAX_NVIM_DIR/ports/termux/minmax-phosphor.properties"
printf '%s\n' 'surface = #151822' > "$MINMAX_NVIM_DIR/ports/termux/minmax-phosphor-launcher.properties"
termux-reload-settings() { return 0; }
link_termux_colors
[[ -L "$HOME/.termux/colors.properties" ]] || {
	echo "FAIL Termux terminal palette was not linked" >&2
	exit 1
}
[[ -L "$HOME/.termux/launcher-theme.properties" ]] || {
	echo "FAIL Termux Launcher palette was not linked" >&2
	exit 1
}
[[ "$(readlink "$HOME/.termux/launcher-theme.properties")" == "$MINMAX_NVIM_DIR/ports/termux/minmax-phosphor-launcher.properties" ]] || {
	echo "FAIL Termux Launcher palette points to the wrong source" >&2
	exit 1
}
[[ -L "$HOME/.config/zsh" ]] || { echo "FAIL Zsh XDG config link"; exit 1; }
[[ -f "$PREFIX/etc/zshenv" ]] || { echo "FAIL Termux system zshenv"; exit 1; }
grep -Fq 'export ZDOTDIR="$XDG_CONFIG_HOME/zsh"' "$PREFIX/etc/zshenv" || {
	echo "FAIL Termux ZDOTDIR setup"
	exit 1
}
[[ "$(readlink "$HOME/.termux/shell")" == "$PREFIX/bin/zsh" ]] || {
	echo "FAIL Termux default shell target"
	exit 1
}
[[ "$(cat "$CHSH_LOG")" == "-s zsh" ]] || {
	echo "FAIL Termux chsh invocation"
	exit 1
}

link_zsh
[[ "$(wc -l < "$CHSH_LOG")" -eq 1 ]] || {
	echo "FAIL Termux Zsh shell selection is not idempotent"
	exit 1
}

echo "PASS Termux Zsh XDG linking and default-shell selection"
