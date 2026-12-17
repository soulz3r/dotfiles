#!/usr/bin/env bash

install_deja() {
	local version="v0.4.2"
	local compiler
	local make_command="make"
	local state_home="${XDG_STATE_HOME:-$HOME/.local/state}"
	local history_file

	case "$PLATFORM" in
		termux)
			compiler="clang"
			if ! command -v go >/dev/null 2>&1 || ! command -v "$compiler" >/dev/null 2>&1; then
				ui_step "Installing Deja build dependencies"
				pkg install -y golang clang || return 1
			fi
			;;
		freebsd)
			compiler="cc"
			make_command="gmake"
			if ! command -v go >/dev/null 2>&1; then
				ui_step "Installing Go build dependency"
				run_privileged pkg install -y go || return 1
			fi
			;;
		arch)
			compiler="gcc"
			if ! command -v go >/dev/null 2>&1 || ! command -v "$compiler" >/dev/null 2>&1; then
				ui_step "Installing Deja build dependencies"
				run_privileged pacman -S --needed go gcc || return 1
			fi
			;;
		*)
			ui_error "Deja source build is not configured for: $PLATFORM"
			return 1
			;;
	esac

	if ! command -v go >/dev/null 2>&1 || ! command -v "$compiler" >/dev/null 2>&1; then
		ui_error "Go and a working C compiler are required to build Deja"
		return 1
	fi
	if ! command -v git >/dev/null 2>&1 || ! command -v "$make_command" >/dev/null 2>&1; then
		ui_error "Git and $make_command are required to build Deja from its source repository"
		return 1
	fi

	local build_dir
	build_dir="$(mktemp -d "${TMPDIR:-/tmp}/deja-build.XXXXXX")" || return 1
	ui_step "Fetching Deja $version from its current repository"
	if ! git clone --quiet --depth 1 --branch "$version" https://github.com/geo-fer/deja.git "$build_dir/deja"; then
		rm -rf -- "$build_dir"
		ui_error "Could not fetch Deja $version source"
		return 1
	fi

	# Deja v0.4.2 provides dupOnto implementations for Linux and Darwin,
	# but omits FreeBSD. Supply the equivalent Dup2 wrapper for FreeBSD before
	# building. This is isolated to the temporary checkout and does not modify
	# the upstream source or the user's working tree.
	if [[ "$PLATFORM" == "freebsd" && ! -f "$build_dir/deja/cmd/deja/stdio_freebsd.go" ]]; then
		cat > "$build_dir/deja/cmd/deja/stdio_freebsd.go" <<'EOF'
//go:build freebsd

package main

import "syscall"

// dupOnto replaces newfd with a duplicate of oldfd. FreeBSD provides Dup2,
// which has the same descriptor-replacement behavior needed by stdio.go.
func dupOnto(oldfd, newfd int) error { return syscall.Dup2(oldfd, newfd) }
EOF
	fi

	ui_step "Building Deja $version with Go and CGO"
	if ! (cd "$build_dir/deja" && export CGO_ENABLED=1 CC="$compiler" && "$make_command" build); then
		rm -rf -- "$build_dir"
		ui_error "Deja source build failed"
		return 1
	fi

	mkdir -p "$HOME/.local/bin" || {
		rm -rf -- "$build_dir"
		return 1
	}
	# Install through a temporary file in the destination directory, then rename
	# it into place. Copying directly over a running executable fails with
	# ETXTBSY on FreeBSD; rename atomically replaces the directory entry while
	# any process using the old executable can finish normally.
	local install_tmp
	install_tmp="$(mktemp "$HOME/.local/bin/.deja.XXXXXX")" || {
		rm -rf -- "$build_dir"
		ui_error "Could not create a temporary Deja installation file"
		return 1
	}
	if ! cp "$build_dir/deja/bin/deja" "$install_tmp" ||
		! chmod 755 "$install_tmp" ||
		! mv -f "$install_tmp" "$HOME/.local/bin/deja"; then
		rm -f -- "$install_tmp"
		rm -rf -- "$build_dir"
		ui_error "Could not install the Deja binary"
		return 1
	fi
	rm -rf -- "$build_dir"

	if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
		ui_warn "$HOME/.local/bin is not on PATH; add it before using Deja"
	fi

	[[ "$state_home" == /* ]] || state_home="$HOME/.local/state"
	history_file="$state_home/zsh/history"
	if [[ -f "$history_file" ]]; then
		if ! "$HOME/.local/bin/deja" import --file "$history_file"; then
			ui_warn "Deja installed, but importing Zsh history failed; run 'deja import --file \"$history_file\"' manually"
		fi
	else
		ui_info "No existing Zsh history file found at $history_file; Deja will learn as you use Zsh"
	fi

	ui_success "Deja $version installed in $HOME/.local/bin"
}

install_neovim_plugins() {
	ensure_freebsd_gmake || return 1

	if ! command -v nvim >/dev/null 2>&1; then
		ui_error "Neovim is not installed; cannot install its plugins"
		return 1
	fi

	# Older Termux shells may still export the retired separate profile name.
	# The shared configuration always uses Neovim's standard XDG config path.
	if [[ "$PLATFORM" == "termux" && "${NVIM_APPNAME:-}" == "nvim-termux" ]]; then
		unset NVIM_APPNAME
	fi

	ui_step "Bootstrapping lazy.nvim and synchronizing Neovim plugins"
	local sync_status=0
	nvim --headless "+Lazy! sync" +qa || sync_status=$?
	if ((sync_status != 0)); then
		ui_error "Neovim plugin synchronization failed"
		return 1
	fi

	# Install parsers only after Lazy has finished its :TSUpdate build.
	# Starting installation in the plugin config races with Lazy's build hook.
	ui_step "Installing Neovim Tree-sitter parsers"
	local treesitter_status=0
	nvim --headless \
		"+lua local parsers = {'c', 'lua', 'vim', 'vimdoc', 'bash', 'query', 'markdown', 'markdown_inline', 'json', 'yaml', 'toml', 'html', 'css', 'javascript', 'typescript', 'python', 'rust', 'cmake', 'make', 'gdscript', 'typst', 'haskell'}; local process = require('nvim-treesitter').install(parsers); local result = process:wait(300000); if not result or result.code ~= 0 then io.stderr:write('Tree-sitter parser installation failed\\n'); vim.cmd('cquit 1') end" \
		+qa || treesitter_status=$?
	if ((treesitter_status != 0)); then
		ui_error "Neovim Tree-sitter parser installation failed"
		return 1
	fi

	# Verify Telescope itself on every platform. The native FZF sorter is
	# optional; only load it when its compiled shared library exists.
	local verify_status=0
	nvim --headless \
		"+lua local telescope = require('telescope'); local path = vim.fn.stdpath('data') .. '/lazy/telescope-fzf-native.nvim/build/libfzf.so'; if vim.fn.filereadable(path) == 1 then local ok, err = pcall(telescope.load_extension, 'fzf'); if not ok then io.stderr:write('Telescope FZF native verification failed: ' .. tostring(err) .. '\\n'); vim.cmd('cquit 1') end end" \
		+qa || verify_status=$?
	if ((verify_status != 0)); then
		ui_error "Neovim plugins synchronized, but required plugin verification failed"
		return 1
	fi

	ui_success "Neovim plugins synchronized and verified"
}

run_privileged() {
	if [[ "$(id -u)" -eq 0 ]]; then
		"$@"
		return $?
	fi
	local privilege=""
	if command -v sudo >/dev/null 2>&1; then privilege="sudo"
	elif command -v doas >/dev/null 2>&1; then privilege="doas"
	else
		ui_error "Administrator privileges are required. Install sudo or doas, or run this stage as root."
		return 1
	fi
	ui_privilege_notice
	"$privilege" "$@"
}

install_tools() {
	detect_platform

	case "$PLATFORM" in
	freebsd)
		command -v pkg >/dev/null 2>&1 || {
			ui_error "FreeBSD pkg is unavailable"
			return 1
		}
		install_freebsd_packages || return 1
		if [[ "${INSTALL_PROFILE:-desktop}" == desktop ]]; then
			install_freebsd_gpu_support || return 1
		fi
		;;
	arch)
		command -v pacman >/dev/null 2>&1 || {
			ui_error "pacman is unavailable; this does not look like a usable Arch installation"
			return 1
		}
		ui_step "Official repository packages"
		run_privileged pacman -Syu --needed "${ARCH_PACKAGES[@]}" || return 1
		ui_success "Official repository packages reconciled"
		if (("${#AUR_PACKAGES[@]}">0)); then
			install_paru || return 1
			install_aur_packages || return 1
			ui_success "AUR packages reconciled"
		else
			ui_info "No AUR packages are selected for the ${INSTALL_PROFILE:-desktop} profile"
		fi
		;;
	termux)
		command -v pkg >/dev/null 2>&1 || {
			ui_error "Termux pkg is unavailable; run the installer inside the Termux app"
			return 1
		}
		ui_step "Refreshing Termux package metadata"
		pkg update || return 1
		ui_success "Termux package metadata refreshed"
		local current=0 updates=0 missing=0
		INSTALL_PACKAGE_UPDATES=0
		if declare -F termux_package_plan_counts >/dev/null 2>&1; then
			read -r current updates missing <<< "$(termux_package_plan_counts)"
		fi
		ui_step "Upgrading installed Termux packages"
		pkg upgrade -y || return 1
		ui_success "Installed Termux packages upgraded"
		INSTALL_PACKAGE_UPDATES="$updates"
		ui_step "Reconciling requested Termux packages"
		pkg install -y "${TERMUX_PACKAGES[@]}" || return 1
		ui_success "Requested Termux packages reconciled"
		;;
	windows)
		ui_warn 'Windows package installation is not implemented yet.'
		return 1
		;;
	*)
		ui_error "Unsupported platform: $PLATFORM"
		return 1
		;;
	esac
}
