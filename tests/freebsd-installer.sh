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
	if [[ "$1" == "pkg" ]]; then
		case "$2" in
			update) return 0 ;;
			install)
				local arg package_count=0
				MOCK_INSTALL_CALLS+=("pkg $*")
				MOCK_INSTALL_ARGS="$*"
				for arg in "${@:4}"; do
					[[ "$arg" == -* ]] || package_count=$((package_count + 1))
				done
				if [[ "${MOCK_FAIL_BATCH:-0}" == "1" && "$package_count" -gt 1 ]]; then
					return 1
				fi
				if [[ "${MOCK_INSTALL_NO_REGISTER:-0}" == "1" ]]; then
					return 0
				fi
				for arg in "${@:4}"; do
					[[ "$arg" == -* ]] && continue
					MOCK_INSTALLED="${MOCK_INSTALLED:+$MOCK_INSTALLED }$arg"
				done
				return 0
				;;
		esac
	fi
	"$@"
}
pkg() {
	case "$1" in
		update) return 0 ;;
		info)
			case " ${MOCK_INSTALLED:-} " in *" $3 "*) return 0 ;; *) return 1 ;; esac
			;;
		search)
			[[ "${MOCK_MISSING:-}" == "$6" ]] && return 0
			printf '%s-1.0\n' "$6"
			;;
		install)
			MOCK_INSTALL_ARGS="$*"
			shift
			if [[ "${MOCK_INSTALL_NO_REGISTER:-0}" == "1" ]]; then
				return 0
			fi
			while (($# > 0)); do
				case "$1" in -*) shift ;; *) MOCK_INSTALLED="${MOCK_INSTALLED:+$MOCK_INSTALLED }$1"; shift ;; esac
			done
			return 0
			;;
		*) return 1 ;;
	esac
}
install_maple_font_freebsd() { return 0; }

PLATFORM="freebsd"
FREEBSD_PACKAGES=(git kitty)
MOCK_INSTALL_ARGS=""
MOCK_INSTALL_CALLS=()
unset MOCK_INSTALLED MOCK_FAIL_BATCH MOCK_INSTALL_NO_REGISTER MOCK_MISSING

install_freebsd_packages || {
	echo "FAIL valid FreeBSD package set was rejected" >&2
	exit 1
}
[[ "${MOCK_INSTALL_CALLS[0]:-}" == "pkg install -U -y git kitty" ]] || {
	echo "FAIL supported packages were not passed to pkg as a single batch: ${MOCK_INSTALL_CALLS[0]:-<no install call>}" >&2
	exit 1
}
[[ "${#MOCK_INSTALL_CALLS[@]}" -eq 1 ]] || {
	printf 'FAIL expected one batch install and no retries, got %s call(s): %s\n' "${#MOCK_INSTALL_CALLS[@]}" "${MOCK_INSTALL_CALLS[*]}" >&2
	exit 1
}
[[ "${MOCK_INSTALLED:-}" == "git kitty" ]] || {
	echo "FAIL batch installation did not register every requested package: ${MOCK_INSTALLED:-<none>}" >&2
	exit 1
}

# A failed batch transaction must retry only packages still missing.
FREEBSD_PACKAGES=(git kitty)
unset MOCK_INSTALLED
MOCK_FAIL_BATCH=1
MOCK_INSTALL_CALLS=()
install_freebsd_packages || {
	echo "FAIL a recoverable batch failure should succeed after individual retries" >&2
	exit 1
}
[[ "${MOCK_INSTALLED:-}" == "git kitty" ]] || {
	echo "FAIL individual retries did not register every requested package: ${MOCK_INSTALLED:-<none>}" >&2
	exit 1
}
[[ "${#MOCK_INSTALL_CALLS[@]}" -eq 3 ]] || {
	echo "FAIL expected one batch attempt and two individual retries, got ${#MOCK_INSTALL_CALLS[@]}" >&2
	exit 1
}
unset MOCK_FAIL_BATCH

# A successful pkg exit status is not enough; the installed database must confirm it.
FREEBSD_PACKAGES=(git)
unset MOCK_INSTALLED
MOCK_INSTALL_NO_REGISTER=1
if install_freebsd_packages >/dev/null 2>&1; then
	echo "FAIL unregistered package installation must not report success" >&2
	exit 1
fi
unset MOCK_INSTALL_NO_REGISTER

# An unavailable required package must cause the package stage to fail.
MOCK_MISSING=git
if install_freebsd_packages >/dev/null 2>&1; then
	echo "FAIL an unavailable required package must not report success" >&2
	exit 1
fi
unset MOCK_MISSING

# Already-installed packages are a successful no-op.
FREEBSD_PACKAGES=(git)
MOCK_INSTALLED="git"
MOCK_INSTALL_ARGS=""
MOCK_INSTALL_CALLS=()
install_freebsd_packages || {
	echo "FAIL already-installed FreeBSD packages must be a successful no-op" >&2
	exit 1
}
[[ "${#MOCK_INSTALL_CALLS[@]}" -eq 0 ]] || {
	echo "FAIL already-installed packages must not trigger pkg install" >&2
	exit 1
}
unset MOCK_INSTALLED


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
unset MOCK_INSTALLED
MOCK_PLAN="FAIL|git"
if install_freebsd_packages >/dev/null 2>&1; then
	echo "FAIL FreeBSD dependency preflight errors must propagate" >&2
	exit 1
fi

MOCK_PLAN="OK|git"
unset MOCK_INSTALLED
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

# A missing pkg-config command must trigger installation of pkgconf.
PKGCONF_TEST_ROOT="$(mktemp -d)"
PKGCONF_BIN="$PKGCONF_TEST_ROOT/bin"
mkdir -p "$PKGCONF_BIN"
ORIGINAL_PATH="$PATH"
PATH="$PKGCONF_BIN"
export PATH
PKGCONF_INSTALL_ARGS=""
run_privileged() {
	if [[ "$1" == "pkg" && "$2" == "install" ]]; then
		PKGCONF_INSTALL_ARGS="$*"
		printf '#!/bin/sh\nexit 0\n' > "$PKGCONF_BIN/pkgconf"
		/bin/chmod 755 "$PKGCONF_BIN/pkgconf"
		return 0
	fi
	return 1
}
ensure_freebsd_pkgconf || {
	echo "FAIL missing pkg-config should install pkgconf automatically" >&2
	exit 1
}
[[ "$PKGCONF_INSTALL_ARGS" == "pkg install -U -y pkgconf" ]] || {
	echo "FAIL pkgconf install command was incorrect: $PKGCONF_INSTALL_ARGS" >&2
	exit 1
}
PATH="$ORIGINAL_PATH"
export PATH
rm -rf -- "$PKGCONF_TEST_ROOT"

# A missing Deno executable must trigger pkg install before yt-dlp checks it.
DENO_TEST_ROOT="$(mktemp -d)"
DENO_BIN="$DENO_TEST_ROOT/bin"
mkdir -p "$DENO_BIN"
ORIGINAL_PATH="$PATH"
PATH="$DENO_BIN"
DENO_INSTALL_ARGS=""
DENO_UPGRADE_ARGS=""
run_privileged() {
	if [[ "$1" == "pkg" && "$2" == "install" ]]; then
		DENO_INSTALL_ARGS="$*"
		printf '#!/bin/sh\nexit 0\n' > "$DENO_BIN/deno"
		/bin/chmod 755 "$DENO_BIN/deno"
		return 0
	fi
	if [[ "$1" == "pkg" && "$2" == "upgrade" ]]; then
		DENO_UPGRADE_ARGS="$*"
		return 0
	fi
	return 1
}
ensure_freebsd_deno || {
	echo "FAIL missing Deno should be installed automatically" >&2
	exit 1
}
[[ "$DENO_INSTALL_ARGS" == "pkg install -U -y deno" ]] || {
	echo "FAIL Deno install command was incorrect: $DENO_INSTALL_ARGS" >&2
	exit 1
}
[[ "$DENO_UPGRADE_ARGS" == "pkg upgrade -y deno" ]] || {
	echo "FAIL Deno runtime update was not performed: $DENO_UPGRADE_ARGS" >&2
	exit 1
}
PATH="$ORIGINAL_PATH"
export PATH
rm -rf -- "$DENO_TEST_ROOT"

# Missing GNU Make must be installed before native Neovim plugins are synchronized.
GMAKE_TEST_ROOT="$(mktemp -d)"
GMAKE_BIN="$GMAKE_TEST_ROOT/bin"
mkdir -p "$GMAKE_BIN"
ORIGINAL_PATH="$PATH"
PATH="$GMAKE_BIN"
export PATH
GMAKE_INSTALL_ARGS=""
run_privileged() {
	if [[ "$1" == "pkg" && "$2" == "install" ]]; then
		GMAKE_INSTALL_ARGS="$*"
		printf '#!/bin/sh\nexit 0\n' > "$GMAKE_BIN/gmake"
		/bin/chmod 755 "$GMAKE_BIN/gmake"
		return 0
	fi
	return 1
}
ensure_freebsd_gmake || {
	echo "FAIL missing GNU Make should install gmake automatically" >&2
	exit 1
}
[[ "$GMAKE_INSTALL_ARGS" == "pkg install -U -y gmake" ]] || {
	echo "FAIL GNU Make install command was incorrect: $GMAKE_INSTALL_ARGS" >&2
	exit 1
}
PATH="$ORIGINAL_PATH"
export PATH
rm -rf -- "$GMAKE_TEST_ROOT"

# FreeBSD CLIAMP patches must keep upstream fallback implementations out
# of the FreeBSD build, otherwise Go reports duplicate declarations.
CLIAMP_TEST_ROOT="$(mktemp -d)"
mkdir -p "$CLIAMP_TEST_ROOT/mediactl" "$CLIAMP_TEST_ROOT/cmd"
printf '%s\n' '//go:build !linux && !windows && (!darwin || !cgo)' 'package mediactl' > "$CLIAMP_TEST_ROOT/mediactl/service_stub.go"
printf '%s\n' '//go:build !linux' 'package cmd' > "$CLIAMP_TEST_ROOT/cmd/protocol_other.go"
patch_freebsd_go_fallback_tags "$CLIAMP_TEST_ROOT" || {
	echo "FAIL CLIAMP fallback build constraints were not patched" >&2
	exit 1
}
grep -Fxq '//go:build !linux && !windows && !freebsd && (!darwin || !cgo)' "$CLIAMP_TEST_ROOT/mediactl/service_stub.go" || {
	echo "FAIL mediactl stub still matches FreeBSD" >&2
	exit 1
}
grep -Fxq '//go:build !linux && !freebsd' "$CLIAMP_TEST_ROOT/cmd/protocol_other.go" || {
	echo "FAIL protocol fallback still matches FreeBSD" >&2
	exit 1
}
rm -rf -- "$CLIAMP_TEST_ROOT"

# Neovim plugin synchronization must select the Termux profile explicitly,
# rather than inheriting the interactive shell's environment by accident.
NVIM_TEST_ROOT="$(mktemp -d)"
export NVIM_TEST_LOG="$NVIM_TEST_ROOT/nvim.log"
cat > "$NVIM_TEST_ROOT/gmake" <<'EOF'
#!/bin/sh
exit 0
EOF
/bin/chmod 755 "$NVIM_TEST_ROOT/gmake"
cat > "$NVIM_TEST_ROOT/nvim" <<'EOF'
#!/bin/sh
printf '%s|%s\n' "${NVIM_APPNAME:-default}" "$*" >> "$NVIM_TEST_LOG"
EOF
/bin/chmod 755 "$NVIM_TEST_ROOT/nvim"
ORIGINAL_PATH="$PATH"
PATH="$NVIM_TEST_ROOT:$PATH"
export PATH
for PLATFORM in freebsd arch termux; do
	install_neovim_plugins || {
		echo "FAIL Neovim plugin sync failed on $PLATFORM" >&2
		exit 1
	}
done
grep -Fxq 'default|--headless +Lazy! sync +qa' "$NVIM_TEST_LOG" || {
	echo "FAIL desktop Neovim profile was not used for FreeBSD/Arch" >&2
	exit 1
}
grep -Fxq 'nvim-termux|--headless +Lazy! sync +qa' "$NVIM_TEST_LOG" || {
	echo "FAIL Termux Neovim profile was not selected explicitly" >&2
	exit 1
}
grep -Fq 'default|--headless +lua local ok, err = pcall' "$NVIM_TEST_LOG" || {
	echo "FAIL desktop Neovim native Telescope extension was not verified" >&2
	exit 1
}
grep -Fq "nvim-termux|--headless +lua assert(require('telescope')" "$NVIM_TEST_LOG" || {
	echo "FAIL Termux Neovim Telescope startup was not verified" >&2
	exit 1
}
PATH="$ORIGINAL_PATH"
export PATH
rm -rf -- "$NVIM_TEST_ROOT"

# Preserve both Git global config locations when both already exist.
GIT_TEST_ROOT="$(mktemp -d)"
export HOME="$GIT_TEST_ROOT/home"
export XDG_CONFIG_HOME="$GIT_TEST_ROOT/config"
mkdir -p "$HOME" "$XDG_CONFIG_HOME/git"
cat > "$HOME/.gitconfig" <<'EOF'
[user]
	name = legacy home config
	email = legacy@example.invalid
EOF
cat > "$XDG_CONFIG_HOME/git/config.local" <<'EOF'
[user]
	name = xdg local config
EOF
source "$ROOT/utils/symlinks"
link_git || {
	echo "FAIL Git config linker should preserve both existing global config files" >&2
	exit 1
}
[[ -f "$HOME/.gitconfig" && -f "$XDG_CONFIG_HOME/git/config.local" ]] || {
	echo "FAIL Git config linker replaced an existing personal config" >&2
	exit 1
}
[[ -L "$XDG_CONFIG_HOME/git/config" && -L "$XDG_CONFIG_HOME/git/ignore" ]] || {
	echo "FAIL Git defaults were not linked into XDG" >&2
	exit 1
}
[[ "$(git config --global --get user.name)" == "legacy home config" ]] || {
	echo "FAIL legacy ~/.gitconfig should retain precedence" >&2
	exit 1
}
rm -rf -- "$GIT_TEST_ROOT"

echo "PASS FreeBSD package discovery and dependency failure handling"
echo "PASS FreeBSD pkgconf dependency installation"
echo "PASS FreeBSD GNU Make dependency installation"
echo "PASS FreeBSD Deno dependency installation"
echo "PASS Git config coexistence and user-state preservation"
