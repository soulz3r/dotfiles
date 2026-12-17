#!/usr/bin/env bash

link_nvim() {
	local source_dir="$CONFIG_DIR/nvim"
	local legacy_dir="$CONFIG_HOME/nvim-termux"
	local legacy_target
	local status

	if ! command -v nvim >/dev/null 2>&1; then
		ui_info "Skipping Neovim configuration; Neovim is not installed"
		return 0
	fi

	[[ -f "$source_dir/init.lua" ]] || {
		ui_error "Neovim config not found: $source_dir/init.lua"
		return 1
	}

	# Remove only the exact legacy Termux profile symlink created by dotfiles.
	# Real user directories are preserved.
	if [[ -L "$legacy_dir" ]]; then
		legacy_target="$(readlink -- "$legacy_dir")"
		if [[ "$legacy_target" == "$CONFIG_DIR/nvim-termux" ]]; then
			rm -- "$legacy_dir" || return 1
			ui_info "Removed legacy Neovim profile link: $legacy_dir"
		fi
	fi

	if check_existing "$source_dir" "$CONFIG_HOME/nvim"; then
		return 0
	else
		status=$?
		((status == 2)) && return 0
		return 1
	fi
}

link_vim() {
	local source_dir="$CONFIG_DIR/vim"
	local dest_dir="$CONFIG_HOME/vim"
	local state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/vim"
	local launcher="$HOME/.vimrc"
	local legacy_path legacy_target temp_file

	if ! command -v vim >/dev/null 2>&1; then
		ui_info "Skipping standalone Vim configuration; Vim is not installed"
		return 0
	fi

	[[ -f "$source_dir/vimrc" ]] || {
		ui_error "Vim config not found: $source_dir/vimrc"
		return 1
	}

	# Remove only the exact legacy config symlinks created by older versions.
	if [[ -L "$launcher" ]]; then
		legacy_target="$(readlink -- "$launcher")"
		if [[ "$legacy_target" == "$source_dir/vimrc" ]]; then
			rm -- "$launcher" || return 1
			ui_info "Removed legacy Vim config link: $launcher"
		elif ! grep -Fqx '" managed by dotfiles: Vim XDG launcher' "$launcher" 2>/dev/null; then
			ui_error "Refusing to replace unmanaged Vim startup link: $launcher -> $legacy_target"
			return 1
		fi
	elif [[ -e "$launcher" ]] &&
		! grep -Fqx '" managed by dotfiles: Vim XDG launcher' "$launcher"; then
		ui_error "Existing Vim startup file contains user configuration: $launcher"
		ui_info "Move your existing settings into $dest_dir/vimrc before enabling the managed launcher"
		return 1
	fi

	# ~/.vim is still a valid runtime/state directory. Remove only the old
	# whole-directory symlink; never delete or replace a real user directory.
	if [[ -L "$HOME/.vim" ]]; then
		legacy_target="$(readlink -- "$HOME/.vim")"
		if [[ "$legacy_target" == "$source_dir" ]]; then
			rm -- "$HOME/.vim" || return 1
			ui_info "Removed legacy Vim config link: $HOME/.vim"
		fi
	elif [[ -e "$HOME/.vim" && ! -d "$HOME/.vim" ]]; then
		ui_error "Refusing to replace non-directory Vim runtime path: $HOME/.vim"
		return 1
	fi

	if [[ -e "$HOME/.vim/vimrc" || -L "$HOME/.vim/vimrc" ]]; then
		ui_error "Legacy Vim startup file takes precedence over XDG: $HOME/.vim/vimrc"
		return 1
	fi

	if [[ -L "$dest_dir" ]] && [[ "$(readlink -- "$dest_dir")" == "$source_dir" ]]; then
		ui_success "Already linked: $dest_dir"
	elif [[ -e "$dest_dir" || -L "$dest_dir" ]]; then
		ui_error "Refusing to replace existing Vim config path: $dest_dir"
		return 1
	else
		link_dot "$source_dir" "$dest_dir" || return 1
	fi

	# Keep all persistent Vim data under XDG_STATE_HOME.
	mkdir -p -- "$state_dir/undo" "$state_dir/swap" "$state_dir/backup" || return 1
	if [[ -e "$HOME/.viminfo" || -L "$HOME/.viminfo" ]]; then
		if [[ ! -e "$state_dir/viminfo" && ! -L "$state_dir/viminfo" ]]; then
			mv -- "$HOME/.viminfo" "$state_dir/viminfo" || return 1
			ui_info "Moved legacy Vim info file to $state_dir/viminfo"
		else
			ui_warn "Keeping $HOME/.viminfo because $state_dir/viminfo already exists"
		fi
	fi

	# Remove only empty state directories left by the previous configuration.
	for legacy_path in "$HOME/.vim/undo" "$HOME/.vim/swap" "$HOME/.vim/backup"; do
		rmdir -- "$legacy_path" 2>/dev/null || true
	done
	rmdir -- "$HOME/.vim" 2>/dev/null || true

	# FreeBSD Vim advertises XDG startup support but does not discover the
	# configured file reliably. This tiny launcher makes startup deterministic.
	temp_file="$(mktemp)" || return 1
	cat >"$temp_file" <<'EOF'
" managed by dotfiles: Vim XDG launcher
let s:vim_config_home = empty($XDG_CONFIG_HOME) ? expand('$HOME/.config') : $XDG_CONFIG_HOME
execute 'source' fnameescape(s:vim_config_home . '/vim/vimrc')
unlet s:vim_config_home
EOF
	chmod 644 "$temp_file" || { rm -f -- "$temp_file"; return 1; }
	mv -- "$temp_file" "$launcher" || { rm -f -- "$temp_file"; return 1; }
	ui_success "Configured Vim XDG startup through $launcher"
}
