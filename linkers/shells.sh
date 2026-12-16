#!/usr/bin/env bash

link_bash() {
	local source_dir="$CONFIG_DIR/bash"
	local dest_dir="$CONFIG_HOME/bash"
	local legacy_main_line='source "${XDG_CONFIG_HOME:-$HOME/.config}/bash/main"'
	local legacy_home_line='source "$HOME/.config/bash/main"'
	local broken_legacy_line='source \"$HOME/.config/bash/main\"'
	local temp_file="$HOME/.bashrc.tmp.$$"
	local status file obsolete_line

	[[ -f "$source_dir/bashrc" && -f "$source_dir/environment" && -f "$source_dir/aliases" ]] || {
		ui_error "Bash configuration is incomplete: $source_dir"
		return 1
	}

	# Convert the previous whole-directory symlink into a real XDG directory.
	# This leaves room for machine-local files without putting them in the repo.
	prepare_tool_config_dir "$source_dir" "$dest_dir" "$source_dir" || return 1

	for file in bashrc environment aliases; do
		if check_existing "$source_dir/$file" "$dest_dir/$file"; then
			:
		else
			status=$?
			((status == 2)) || return 1
		fi
	done

	# Keep tracked user functions in the repository; local overrides remain in
	# the untracked ~/.config/bash/local file.
	if check_existing "$source_dir/functions" "$dest_dir/functions"; then
		:
	else
		status=$?
		((status == 2)) || return 1
	fi

	touch "$HOME/.bashrc" || return 1

	# Replace only source lines written by older dotfiles versions.
	for obsolete_line in "$legacy_main_line" "$legacy_home_line" "$broken_legacy_line"; do
		if grep -Fqx "$obsolete_line" "$HOME/.bashrc"; then
			grep -Fvx "$obsolete_line" "$HOME/.bashrc" >"$temp_file" || {
				status=$?
				((status == 1)) || { rm -f -- "$temp_file"; return 1; }
			}
			cat "$temp_file" >"$HOME/.bashrc" || { rm -f -- "$temp_file"; return 1; }
			rm -f -- "$temp_file"
		fi
	done

	if ! grep -Fq '# BEGIN dotfiles: Bash XDG config' "$HOME/.bashrc"; then
		cat >>"$HOME/.bashrc" <<'EOF'

# BEGIN dotfiles: Bash XDG config
if [[ -r "${XDG_CONFIG_HOME:-$HOME/.config}/bash/bashrc" ]]; then
    source "${XDG_CONFIG_HOME:-$HOME/.config}/bash/bashrc"
fi
# END dotfiles: Bash XDG config
EOF
		ui_success "Configured Bash XDG startup in $HOME/.bashrc"
	fi

	# Bash reads only the first available login profile in this order.
	local login_profile=""
	local profile
	for profile in "$HOME/.bash_profile" "$HOME/.bash_login" "$HOME/.profile"; do
		if [[ -f "$profile" ]]; then
			login_profile="$profile"
			break
		fi
	done
	[[ -n "$login_profile" ]] || login_profile="$HOME/.bash_profile"

	if ! grep -Fq '# BEGIN dotfiles: Bash login shell' "$login_profile" 2>/dev/null &&
		! grep -Fq '.bashrc' "$login_profile" 2>/dev/null; then
		cat >>"$login_profile" <<'EOF'

# BEGIN dotfiles: Bash login shell
if [ -n "${BASH_VERSION:-}" ] && [ -f "$HOME/.bashrc" ]; then
    . "$HOME/.bashrc"
fi
# END dotfiles: Bash login shell
EOF
		ui_success "Configured Bash login startup in $login_profile"
	fi
}

link_zsh() {
	local source_dir="$CONFIG_DIR/zsh"
	local system_source="$source_dir/system.zshenv"
	local system_target legacy_system_target=""
	local state_home="${XDG_STATE_HOME:-}"
	local cache_home="${XDG_CACHE_HOME:-}"
	[[ "$state_home" == /* ]] || state_home="$HOME/.local/state"
	[[ "$cache_home" == /* ]] || cache_home="$HOME/.cache"
	local state_dir="$state_home/zsh"
	local cache_dir="$cache_home/zsh"
	local legacy_history="$HOME/.histfile"
	local legacy_compdump="$HOME/.zcompdump"
	local privilege=""
	local temp_file
	local status

	[[ -f "$source_dir/.zshrc" && -f "$source_dir/.zshenv" && -f "$system_source" ]] || {
		ui_error "Zsh configuration is incomplete: $source_dir"
		return 1
	}

	if check_existing "$source_dir" "$CONFIG_HOME/zsh"; then
		:
	else
		status=$?
		((status == 2)) && return 0
		return 1
	fi

	case "$PLATFORM" in
		freebsd) system_target="/usr/local/etc/zshenv"; legacy_system_target="/etc/zshenv" ;;
		arch) system_target="/etc/zshenv" ;;
		termux) system_target="${PREFIX:-/data/data/com.termux/files/usr}/etc/zshenv" ;;
		*) ui_error "Zsh startup linking is unsupported on $PLATFORM"; return 1 ;;
	esac

	mkdir -p -- "$state_dir" "$cache_dir" || return 1

	# Preserve existing history and completion data when migrating to XDG paths.
	if [[ -f "$legacy_history" && ! -e "$state_dir/history" ]]; then
		mv -- "$legacy_history" "$state_dir/history" || return 1
		ui_info "Moved Zsh history to $state_dir/history"
	elif [[ -f "$legacy_history" ]]; then
		ui_warn "Keeping existing $legacy_history; $state_dir/history already exists"
	fi
	if [[ -f "$legacy_compdump" && ! -e "$cache_dir/zcompdump" ]]; then
		mv -- "$legacy_compdump" "$cache_dir/zcompdump" || return 1
		ui_info "Moved Zsh completion cache to $cache_dir/zcompdump"
	fi

	# Set ZDOTDIR before Zsh looks for user startup files.
	if ! grep -Fq '# BEGIN dotfiles: Zsh XDG config' "$system_target" 2>/dev/null; then
		mkdir -p -- "$(dirname -- "$system_target")" || return 1
		temp_file="$(mktemp)" || return 1
		if [[ -s "$system_target" ]]; then printf '\n' >"$temp_file"; else : >"$temp_file"; fi
		cat "$system_source" >>"$temp_file" || { rm -f -- "$temp_file"; return 1; }

		if [[ -w "$system_target" || ( ! -e "$system_target" && -w "$(dirname -- "$system_target")" ) ]]; then
			tee -a "$system_target" <"$temp_file" >/dev/null || { rm -f -- "$temp_file"; return 1; }
		else
			ui_privilege_notice
			if command -v doas >/dev/null 2>&1; then privilege=doas
			elif command -v sudo >/dev/null 2>&1; then privilege=sudo
			else rm -f -- "$temp_file"; ui_error "doas or sudo is required to configure $system_target"; return 1
			fi
			"$privilege" tee -a "$system_target" <"$temp_file" >/dev/null || { rm -f -- "$temp_file"; return 1; }
		fi
		rm -f -- "$temp_file"
		ui_success "Configured Zsh XDG startup directory in $system_target"
	else
		ui_success "Zsh XDG startup directory already configured in $system_target"
	fi

	# Termux selects its login shell through ~/.termux/shell. This is a
	# user-level setting and chsh accepts a name relative to $PREFIX/bin.
	if [[ "$PLATFORM" == "termux" ]]; then
		local shell_link="$HOME/.termux/shell"
		local expected_shell="${PREFIX:-/data/data/com.termux/files/usr}/bin/zsh"

		if [[ -L "$shell_link" ]] && [[ "$(readlink -- "$shell_link")" == "$expected_shell" ]]; then
			ui_success "Zsh is already the Termux login shell"
		else
			if ! command -v chsh >/dev/null 2>&1; then
				ui_error "Termux chsh is unavailable; install termux-tools to set Zsh as the login shell"
				return 1
			fi
			ui_step "Setting Zsh as the Termux login shell"
			chsh -s zsh || {
				ui_error "Could not set Zsh as the Termux login shell"
				return 1
			}
			if [[ ! -L "$shell_link" ]] || [[ "$(readlink -- "$shell_link")" != "$expected_shell" ]]; then
				ui_error "Termux did not select the expected Zsh executable: $expected_shell"
				return 1
			fi
			ui_success "Zsh is now the Termux login shell; restart the Termux session to use it"
		fi
	fi

	# Remove only the obsolete managed block previously written to /etc/zshenv.
	if [[ -n "$legacy_system_target" ]] && grep -Fq '# BEGIN dotfiles: Zsh XDG config' "$legacy_system_target" 2>/dev/null; then
		temp_file="$(mktemp)" || return 1
		awk '
			/^# BEGIN dotfiles: Zsh XDG config$/ { skip=1; next }
			/^# END dotfiles: Zsh XDG config$/ { skip=0; next }
			!skip { print }
		' "$legacy_system_target" >"$temp_file" || { rm -f -- "$temp_file"; return 1; }
		if [[ -w "$legacy_system_target" ]]; then
			cat "$temp_file" >"$legacy_system_target" || { rm -f -- "$temp_file"; return 1; }
		else
			[[ -n "$privilege" ]] || {
				if command -v doas >/dev/null 2>&1; then privilege=doas
				elif command -v sudo >/dev/null 2>&1; then privilege=sudo
				else rm -f -- "$temp_file"; return 1
				fi
			}
			ui_privilege_notice
			"$privilege" tee "$legacy_system_target" <"$temp_file" >/dev/null || { rm -f -- "$temp_file"; return 1; }
		fi
		rm -f -- "$temp_file"
		ui_info "Removed obsolete Zsh startup block from $legacy_system_target"
	fi

	# Remove only links created by earlier dotfiles versions; preserve real files.
	if [[ -L "$HOME/.zshrc" ]] && [[ "$(readlink -- "$HOME/.zshrc")" == "$source_dir/.zshrc" ]]; then
		rm -- "$HOME/.zshrc" || return 1
		ui_info "Removed legacy Zsh startup link: $HOME/.zshrc"
	elif [[ -e "$HOME/.zshrc" || -L "$HOME/.zshrc" ]]; then
		ui_warn "Leaving existing $HOME/.zshrc untouched; Zsh reads ~/.config/zsh/.zshrc"
	fi
	if [[ -L "$HOME/.zshenv" ]] && [[ "$(readlink -- "$HOME/.zshenv")" == "$source_dir/.zshenv" ]]; then
		rm -- "$HOME/.zshenv" || return 1
		ui_info "Removed legacy Zsh startup link: $HOME/.zshenv"
	elif [[ -e "$HOME/.zshenv" || -L "$HOME/.zshenv" ]]; then
		ui_warn "Leaving existing $HOME/.zshenv untouched; system zshenv selects ~/.config/zsh"
	fi
}


link() {
	local linked_before="${INSTALL_LINKED_COUNT:-0}"
	detect_platform
	link_legacy_cleanup || return 1
	ui_step "Linking managed configurations"
	if [[ -n "${INSTALL_COMPONENT:-}" ]]; then
		local -a component_dots=()
		case "$INSTALL_COMPONENT" in
			shells)
				local component_links_before="${INSTALL_LINKED_COUNT:-0}"
				ui_step "Shells"
				component_dots=("$CONFIG_DIR/fish")
				link_array component_dots || return 1
				link_zsh || return 1
				link_bash || return 1
				if ((INSTALL_LINKED_COUNT > component_links_before)); then INSTALL_NEXT_STEPS+=("Restart the shell or log out and back in to load the updated shell configuration."); fi
				;;
			editors)
				ui_step "Editors"
				link_vim || return 1
				link_nvim || return 1
				;;
			desktop)
				ui_step "Desktop"
				[[ "${INSTALL_PROFILE:-desktop}" == desktop ]] || { ui_error "The desktop component requires the desktop profile"; return 1; }
				if [[ "$PLATFORM" == freebsd || ( "$PLATFORM" == arch && "${INSTALL_COMPOSITOR:-hyprland}" == i3 ) ]]; then
					link_i3 || return 1
					link_xinitrc || return 1
					if [[ "$PLATFORM" == arch ]]; then
						component_dots=("$CONFIG_DIR/launcher")
						link_array component_dots || return 1
					fi
				fi
				if [[ "$PLATFORM" == arch && "${INSTALL_COMPOSITOR:-hyprland}" == hyprland ]]; then
					component_dots=("$CONFIG_DIR/hypr" "$CONFIG_DIR/launcher" "$CONFIG_DIR/waybar")
					link_array component_dots || return 1
				fi
				;;
			codex)
				ui_step "Codex"
				link_codex || return 1
				;;
			tools)
				ui_step "Tools"
				link_tools || return 1
				link_git || return 1

				link_lazygit || return 1

				if [[ "$PLATFORM" != termux ]]; then link_btop || return 1; fi
				link_lsd || return 1
				link_starship || return 1
				link_bat || return 1
				link_fastfetch || return 1
				link_tmux || return 1
				link_codex || return 1
				;;
		esac
		return 0
	fi
	case "$PLATFORM" in
	freebsd)
		ui_step "Tools"
		link_tools || return 1
		if [[ "${INSTALL_PROFILE:-desktop}" == desktop ]]; then ui_step "Desktop"; link_i3 || return 1; link_xinitrc || return 1; fi
		ui_step "Profile configurations"
		link_array FREEBSD_DOTS || return 1
		link_git || return 1

		link_lazygit || return 1

		if [[ "$PLATFORM" != termux ]]; then link_btop || return 1; fi
		link_lsd || return 1
		link_starship || return 1
		ui_step "Editors"
		link_vim || return 1
		link_nvim || return 1
		link_bat || return 1
		link_fastfetch || return 1
		link_fontconfig || return 1
		link_codex || return 1
		link_cliamp || return 1
		ui_step "Shells"
		link_zsh || return 1
		link_bash || return 1
		link_tmux || return 1
		;;
	arch)
		ui_step "Tools"
		link_tools || return 1
		if [[ "${INSTALL_PROFILE:-desktop}" == desktop ]]; then ui_step "Desktop"; fi
		if [[ "${INSTALL_PROFILE:-desktop}" == desktop && "${INSTALL_COMPOSITOR:-hyprland}" == i3 ]]; then link_i3 || return 1; link_xinitrc || return 1; fi
		remove_legacy_yazi_link || return 1
		ui_step "Profile configurations"
		link_array ARCH_DOTS || return 1
		link_git || return 1

		link_lazygit || return 1

		if [[ "$PLATFORM" != termux ]]; then link_btop || return 1; fi
		link_lsd || return 1
		link_starship || return 1
		ui_step "Editors"
		link_vim || return 1
		link_nvim || return 1
		link_zplay || return 1
		link_bat || return 1
		remove_legacy_codex_launcher || return 1
		link_codex || return 1
		link_cliamp || return 1
		link_fastfetch || return 1
		link_fontconfig || return 1
		ui_step "Shells"
		link_zsh || return 1
		link_bash || return 1
		link_tmux || return 1
		;;
	termux)
		ui_step "Tools"
		link_tools || return 1
		ui_step "Profile configurations"
		link_array TERMUX_DOTS || return 1
		link_git || return 1

		link_lazygit || return 1

		if [[ "$PLATFORM" != termux ]]; then link_btop || return 1; fi
		link_lsd || return 1
		link_starship || return 1
		ui_step "Editors"
		link_vim || return 1
		link_nvim || return 1
		link_codex || return 1
		link_bat || return 1
		link_fastfetch || return 1
		ui_step "Shells"
		link_zsh || return 1
		link_termux_colors || return 1
		link_bash || return 1
		link_tmux || return 1
		;;
	*)
		ui_error "Symlink installation is not configured for platform: $PLATFORM"
		return 1
		;;
	esac
	if ((INSTALL_LINKED_COUNT > linked_before)); then INSTALL_NEXT_STEPS+=("Restart the shell or log out and back in to load the updated shell configuration."); fi
}
