#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$BASH_SOURCE")/.." && pwd)"
cd "$ROOT"

pass() { printf 'PASS %s\n' "$*"; }
fail() { printf 'FAIL %s\n' "$*" >&2; exit 1; }

for script in install debug utils/ui ui/app.sh ui/header.sh ui/theme.sh ui/terminal.sh ui/status.sh ui/progress.sh ui/prompt.sh ui/menu.sh ui/plan.sh ui/failure.sh ui/summary.sh lib/installer/commands.sh lib/installer/main.sh lib/installer/stages.sh lib/installer/report.sh lib/installer/diagnostics.sh tests/installer-stage.sh tests/fastfetch-layout.sh tests/installer-cli.sh tests/package-manifests.sh installers/common.sh installers/arch.sh installers/freebsd.sh tests/installer-ui.sh tests/freebsd-installer.sh tests/freebsd-package-catalogue.sh tests/termux-smoke.sh tests/xdg-paths.sh tests/i3-linking.sh tests/i3-config.sh tests/freebsd-cliamp-build.sh tests/neovim-plugin-smoke.sh tests/link-safety.sh tests/theme-tools.sh tests/git-config.sh tests/zsh-plugin-startup.sh; do
	bash -n "$script" || fail "Bash syntax: $script"
done

for dir in config/bash config/zplay utils installers linkers ui lib/installer config/launcher/bin config/launcher/lib config/hypr/scripts; do
	[[ -d "$dir" ]] || continue
	while IFS= read -r -d '' script; do
		bash -n "$script" || fail "Bash syntax: $script"
	done < <(find "$dir" -type f \( -name '*.sh' -o ! -name '*.*' \) ! -name '*.py' ! -name '*.md' -print0)
done

while IFS= read -r -d '' script; do
	bash -n "$script" || fail "Bash syntax: $script"
done < <(find config/launcher/integrations/hyprland -type f -name '*.sh' -print0)

while IFS= read -r -d '' script; do
	bash -n "$script" || fail "Bash syntax: $script"
done < <(find config/tools -type f -name '*.sh' -print0)

pass "Bash syntax"

bash tests/i3-smoke.sh || fail "i3 desktop regression tests"
bash tests/fastfetch-layout.sh || fail "Fastfetch centered layout regression tests"
bash tests/theme-tools.sh || fail "MinMax CLI tool theme regression tests"
bash tests/git-config.sh || fail "Git identity and authentication isolation"
bash tests/zsh-plugin-startup.sh || fail "Zsh plugin startup must not access the network"
bash tests/package-manifests.sh || fail "package manifest validation"
bash tests/installer-cli.sh || fail "installer CLI and profile tests"
bash tests/installer-stage.sh || fail "installer stage logging and failure tests"
bash tests/freebsd-installer.sh || fail "FreeBSD installer regression tests"
bash tests/freebsd-gpu.sh || fail "FreeBSD AMD GPU package detection tests"
grep -Fq 'xf86-video-amdgpu' packages/freebsd/amd.txt && grep -Fq 'gpu-firmware-kmod' packages/freebsd/amd.txt || fail "FreeBSD AMD driver and firmware package list is missing"
grep -Fq 'install_freebsd_gpu_support || return 1' installers/common.sh || fail "FreeBSD AMD GPU packages must be installed during package setup"
bash tests/installer-ui.sh || fail "installer UI regression tests"
bash tests/termux-smoke.sh || fail "Termux installer regression tests"
bash tests/xdg-paths.sh || fail "XDG path normalization tests"
bash tests/i3-linking.sh || fail "i3 configuration linking"
bash tests/i3-config.sh || fail "i3 configuration validation"
bash tests/link-safety.sh || fail "safe configuration replacement and backups"
bash tests/codex-linking.sh || fail "Codex configuration linking and workspace permissions"
pass "FreeBSD and Termux installer smoke tests"

if command -v zsh >/dev/null 2>&1; then
	for script in config/tools/*/shared.sh; do
		[[ -f "$script" ]] || continue
		zsh -n "$script" || fail "Bash/Zsh shared module syntax: $script"
	done
fi


python3 -c 'import ast, pathlib; ast.parse(pathlib.Path("config/launcher/bin/desktop-launch.py").read_text())' || fail "Python syntax: desktop-launch.py"
pass "Python syntax"

if command -v zsh >/dev/null 2>&1; then
	for script in config/zsh/.zshenv config/zsh/.zshrc config/zsh/system.zshenv config/zsh/*.zsh config/tools/*/zsh.zsh config/tools/*/shared.sh; do
		[[ -f "$script" ]] || continue
		zsh -n "$script" || fail "Zsh syntax: $script"
	done
	pass "Zsh syntax"
else
	printf 'SKIP Zsh syntax (zsh is not installed)\n'
fi

if command -v fish >/dev/null 2>&1; then
	while IFS= read -r -d '' script; do
		fish --no-execute "$script" || fail "Fish syntax: $script"
	done < <(find config/fish config/tools -type f -name '*.fish' -print0)
	pass "Fish syntax"
else
	printf 'SKIP Fish syntax (fish is not installed)\n'
fi

PROJECT_ROOT="$ROOT"
source "$ROOT/utils/packages"

for dot in "${ARCH_DOTS[@]}" "${TERMUX_DOTS[@]}"; do
	[[ -d "$dot" ]] || fail "Missing dotfile source: $dot"
done

for required in fish nvim-termux; do
	found=0
	for dot in "${TERMUX_DOTS[@]}"; do
		[[ "$dot" == "$CONFIG_DIR/$required" ]] && found=1
	done
	((found == 1)) || fail "Termux is missing shared config: $required"
done

for required in bash zsh zsh-completions git git-delta kitty tmux xclip xorg-server xinit xset fastfetch llvm19 neovim zoxide lsd fzf starship ripgrep fd bat btop yazi lazygit; do
	found=0
	for package in "${FREEBSD_PACKAGES[@]}"; do
		[[ "$package" == "$required" ]] && found=1
	done
	((found == 1)) || fail "FreeBSD package list is missing: $required"
done

for required in fish nvim kitty tmux; do
	found=0
	for dot in "${FREEBSD_DOTS[@]}"; do
		[[ "$dot" == "$CONFIG_DIR/$required" ]] && found=1
	done
	((found == 1)) || fail "FreeBSD is missing shared config: $required"
done

for required in hyprlock git-delta; do
	found=0
	for package in "${ARCH_PACKAGES[@]}"; do
		[[ "$package" == "$required" ]] && found=1
	done
	((found == 1)) || fail "Arch package list is missing: $required"
done

for required in bash fish starship less termux-api fastfetch fzf chafa imagemagick neovim tmux; do
	found=0
	for package in "${TERMUX_PACKAGES[@]}"; do
		[[ "$package" == "$required" ]] && found=1
	done
	((found == 1)) || fail "Termux package list is missing: $required"
done
grep -Fq 'PLATFORM="freebsd"' utils/common || fail "FreeBSD platform detection is missing"
grep -Fq 'install_freebsd_packages' installers/freebsd.sh || fail "FreeBSD package installer is missing"
grep -Fq 'source_dir="$build_dir/source"' installers/freebsd.sh || fail "CLIAMP source checkout must not collide with its binary output path"
grep -Fq 'ensure_freebsd_deno' installers/freebsd.sh || fail "FreeBSD yt-dlp setup must install Deno when missing"
grep -Fq 'pkg install -U -y deno' installers/freebsd.sh || fail "FreeBSD installer must install Deno before checking its executable"
grep -Fq 'NVIM_APPNAME=nvim-termux nvim --headless' installers/common.sh || fail "Termux plugin sync must select its dedicated Neovim profile"
grep -Fq 'run_stage "Neovim plugin sync and verification" install_neovim_plugins' lib/installer/main.sh || fail "Default installation must synchronize Neovim plugins on every supported platform"
! grep -Fq 'Skipping Neovim plugin synchronization outside Arch' lib/installer/main.sh || fail "Neovim plugin synchronization must not be restricted to Arch"
grep -Fq 'export NVIM_APPNAME=nvim-termux' config/tools/termux/shared.sh || fail "Termux shells must select the dedicated Neovim profile"
grep -FRq 'minmax-phosphor-launcher.properties' linkers || fail "Termux must link the MinMax Launcher palette"
grep -FRq 'launcher-theme.properties' linkers || fail "Termux Launcher palette destination is missing"
grep -Fq 'vim.cmd("filetype on")' config/nvim/tests/run.lua || fail "PC Neovim tests must enable filetype detection with -u NONE"
grep -Fq 'vim.cmd("filetype on")' config/nvim-termux/tests/run.lua || fail "Termux Neovim tests must enable filetype detection with -u NONE"
grep -Fq 'pkg search -U -S name -e "$package"' installers/freebsd.sh || fail "FreeBSD package detection must match package names without version suffixes"
grep -Fq 'pkg install -U -y "${packages_to_check[@]}"' installers/freebsd.sh || fail "FreeBSD installer must install the complete missing package set in one pkg transaction"
grep -Fq 'pkg info -e "$package"' installers/freebsd.sh || fail "FreeBSD installer must verify packages against the installed database"
grep -Fq 'Retrying missing package:' installers/freebsd.sh || fail "FreeBSD installer must retry only packages still missing after the batch transaction"
grep -Fq 'run_stage "Maple Mono font" install_maple_font_freebsd' lib/installer/main.sh || fail "FreeBSD font installation must remain an explicit optional stage"
grep -Fq 'doas pkg "$@"' config/tools/packages/shared.sh || fail "FreeBSD package helpers must use doas when needed"
grep -Fq 'set __pkg_command "doas pkg"' config/tools/packages/fish.fish || fail "FreeBSD Fish package abbreviations must use doas"
grep -FRq 'link_zsh' linkers || fail "Cross-platform Zsh linking is missing"
grep -FRq 'link_nvim' linkers || fail "Cross-platform Neovim linking is missing"
grep -FRq 'link_xinitrc' linkers || fail "Xorg desktop profiles must link the managed Xinit startup file"
[[ $(grep -FRhF 'link_xinitrc || return 1' linkers | grep -Fc 'link_xinitrc || return 1') -eq 3 ]] || fail "Xinit startup must be linked on FreeBSD and Arch only"
grep -FRq 'backup="$dest_file.backup.' linkers || fail "i3 config backup naming is missing"
grep -FRq ').$$"' linkers || fail "i3 config backups must include a process ID"
grep -Fq '<family>Maple Mono NF CN</family>' config/fontconfig/60-maple-mono.conf || fail "Fontconfig must fall back to the FreeBSD Maple Mono NF CN family"
grep -Fq 'log_dir="$state_home/dotfiles/logs"' lib/installer/report.sh || fail "Installer logs must be stored in the XDG state directory"
grep -Fq 'make_command="gmake"' installers/common.sh || fail "FreeBSD Deja builds must use GNU Make rather than BSD make"
grep -Fq '"$make_command" build' installers/common.sh || fail "Deja build must use the platform-selected Make executable"
grep -FRq 'run_privileged systemctl enable --now dotfiles-disable-gpp0-wakeup.service' linkers || fail "GPP0 workaround must honor doas/sudo privilege selection"
! grep -FRq 'install_gpp0_wakeup_fix || return 1' linkers || fail "hardware-specific GPP0 workaround must not run during generic linking"
grep -Fq -- '--gpp0-wakeup' lib/installer/commands.sh || fail "GPP0 workaround must be an explicit opt-in installer action"
grep -Fq 'pacman -Sgq "$package"' lib/installer/diagnostics.sh || fail "Arch --check must verify base-devel as a package group, not a package"
grep -Fq 'Hyprland waybar' lib/installer/diagnostics.sh || fail "Arch --check must use the actual Hyprland executable name"
[[ $(grep -FRhF 'link_nvim || return 1' linkers | grep -Fc 'link_nvim || return 1') -eq 3 ]] || fail "Neovim must be linked on FreeBSD, Arch, and Termux"
grep -FRq 'link_tools' linkers || fail "Shared tool tree linking is missing"
grep -FRq 'link_git' linkers || fail "Git tool config linking is missing"
grep -FRq 'link_lsd' linkers || fail "LSD tool config linking is missing"
grep -FRq 'link_starship' linkers || fail "Starship tool config linking is missing"
grep -FRq 'prepare_tool_config_dir' linkers || fail "Legacy whole-directory tool links are not migrated safely"
grep -FRq 'prepare_tool_config_dir "$source_dir" "$dest_dir" "$CONFIG_DIR/bat"' linkers || fail "Legacy bat directory links are not migrated safely"
grep -FRq 'state_home="$HOME/.local/state"' linkers || fail "Zsh state directory must fall back to the XDG default"
grep -FRq 'cache_home="$HOME/.cache"' linkers || fail "Zsh cache directory must fall back to the XDG default"
grep -FRq '[[ "$CONFIG_HOME" == /* ]] || CONFIG_HOME="$HOME/.config"' linkers || fail "Installer must reject relative XDG_CONFIG_HOME values"
grep -Fq 'case "${XDG_CONFIG_HOME:-}" in /*)' config/tools/environment/shared.sh || fail "POSIX shell environment must normalize XDG_CONFIG_HOME"
grep -Fq "string match -rq '^/'" config/tools/environment/fish.fish || fail "Fish environment must reject relative XDG paths"
grep -Fq '== /* ]] || export XDG_CONFIG_HOME' config/zsh/system.zshenv || fail "System Zsh startup must normalize XDG_CONFIG_HOME"
grep -FRq 'link_tmux' linkers || fail "tmux config linking is missing"
grep -FRq '"$source_dir/logo.txt" "$dest_dir/logo.txt"' linkers || fail "Fastfetch ASCII logo linking is missing"
grep -Fq '$XDG_CONFIG_HOME/fastfetch/logo.txt' config/tools/fastfetch/config/config.jsonc || fail "Fastfetch ASCII logo source is missing"
grep -Fq '"type": "os"' config/tools/fastfetch/config/config.jsonc || fail "Fastfetch native OS module is missing"
grep -Fq '"keys": "#B8E49B"' config/tools/fastfetch/config/config.jsonc || fail "Fastfetch keys must use Minmax Phosphor"
! grep -Eq '"(magenta|blue)"' config/tools/fastfetch/config/config.jsonc || fail "Fastfetch must not use the old blue/magenta palette"
grep -Fq '"type": "file"' config/tools/fastfetch/config/config.termux.jsonc || fail "Termux Fastfetch must use the shared color-aware logo backend"
grep -Fq 'config/tools/cargo/shared.sh' config/tools/README.md || grep -Fq 'Cargo' config/tools/README.md || fail "Cargo adapter documentation is missing"
grep -Fq 'config/tools/neovim/shared.sh' config/tools/README.md || grep -Fq 'Neovim' config/tools/README.md || fail "Neovim adapter documentation is missing"
grep -Fq 'set-option -g status on' config/tmux/tmux.conf || fail "tmux status bar must be enabled"
grep -Fq 'copy-pipe-and-cancel' config/tmux/tmux.conf || fail "tmux desktop clipboard binding is missing"
bash -n config/tmux/copy.sh || fail "tmux clipboard helper syntax"
grep -Fq 'set-window-option -g mode-keys vi' config/tmux/tmux.conf || fail "tmux Vim copy mode is missing"
grep -Fq 'set-option -g default-shell /usr/local/bin/zsh' config/tmux/tmux.conf || fail "tmux FreeBSD Zsh default is missing"
grep -Fq 'DOTFILES_TOOLS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/tools"' config/zsh/.zshrc || fail "Zsh must load central tool adapters through XDG"
grep -Fq '/usr/local/llvm19/bin' config/tools/environment/shared.sh || fail "Shared shell environment is missing the FreeBSD LLVM PATH"
grep -Fq '_DOTFILES_TOOLS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/tools"' config/bash/bashrc || fail "Bash must load central tool adapters through XDG"
grep -Fq 'for _module in "$_DOTFILES_TOOLS_DIR"/*/shared.sh' config/bash/bashrc || fail "Bash must load shared tool modules"
grep -Fq 'for _module in "$_DOTFILES_TOOLS_DIR"/*/bash.sh' config/bash/bashrc || fail "Bash must load Bash tool adapters"
grep -Fq 'functions/*.bash' config/bash/bashrc || fail "Bash must load user function files"
grep -FRq 'bash/bashrc' linkers || fail "Bash startup must point to the XDG bashrc"
[[ ! -e config/bash/main ]] || fail "Obsolete Bash main loader must be removed"
[[ $(grep -FRhF 'link_bash || return 1' linkers | grep -Fc 'link_bash || return 1') -eq 3 ]] || fail "Bash must be linked on FreeBSD, Arch, and Termux"
grep -Fq 'if ui_menu' lib/installer/main.sh || fail "Running ./install without arguments must present the interactive menu"
grep -Fq 'installer_run_selected' lib/installer/main.sh || fail "CLI commands must dispatch through the shared installer core"
bash tests/bash-linking.sh || fail "Bash XDG linking and startup"
bash tests/vim-tmux-xdg.sh || fail "Vim and tmux XDG startup/state"
grep -Fq 'for module in "$DOTFILES_TOOLS_DIR"/*/zsh.zsh(N)' config/zsh/.zshrc || fail "Zsh must load Zsh tool adapters"
grep -Fq '/*/fish*.fish' config/fish/conf.d/tools.fish || fail "Fish must load tool-owned Fish adapters"
[[ $(grep -FRhF 'link_zsh || return 1' linkers | grep -Fc 'link_zsh || return 1') -eq 3 ]] || fail "Zsh must be linked on FreeBSD, Arch, and Termux"
grep -FRq 'freebsd) system_target="/usr/local/etc/zshenv"' linkers || fail "FreeBSD Zsh system startup path is missing"
grep -FRq 'arch) system_target="/etc/zshenv"' linkers || fail "Arch Zsh system startup path is missing"
grep -FRq 'termux) system_target="${PREFIX:-/data/data/com.termux/files/usr}/etc/zshenv"' linkers || fail "Termux Zsh system startup path is missing"
grep -Fq "ZVM_VI_INSERT_ESCAPE_BINDKEY='^G'" config/zsh/plugins.zsh || fail "Zsh Ctrl-G insert escape is missing"
grep -Fq 'XDG_DATA_HOME:-$HOME/.local/share}/zsh/plugins' config/zsh/plugins.zsh || fail "Zsh plugins must live outside the dotfiles checkout"
grep -Fq 'config/zsh/plugins/' .gitignore || fail "Legacy in-repo Zsh plugin checkouts must be ignored"
grep -Fq 'config/zsh/local.zsh' .gitignore || fail "Machine-local Zsh overrides must not dirty the checkout"
! grep -Fq 'abbr --add vim nvim' config/tools/neovim/fish.fish || fail "Neovim adapter must not override raw Vim"
grep -Fq 'XDG_CONFIG_HOME/dotfiles/tools' config/fish/conf.d/tools.fish || fail "Fish must load central tool adapters through XDG"
grep -Fq 'source "$__dotfiles_tools/environment/fish.fish"' config/fish/conf.d/tools.fish || fail "Fish must load shared environment in non-interactive sessions"
grep -Fq 'XDG_CONFIG_HOME/dotfiles/tools/fzf/defaults' config/tools/fzf/fish.fish || fail "Fish FZF must use the shared XDG palette path"
grep -Fq '${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/tools/fzf/defaults' config/tools/fzf/shared.sh || fail "Bash/Zsh FZF must use the shared XDG palette path"
grep -Fq 'starship init fish' config/tools/starship/fish.fish || fail "Fish prompt must initialize Starship"
grep -Fq 'eval "$(starship init zsh)"' config/tools/starship/zsh.zsh || fail "Zsh prompt must initialize Starship"
grep -Fq 'eval "$(starship init bash)"' config/tools/starship/bash.sh || fail "Bash prompt must initialize Starship"
[[ $(grep -FRhF 'link_tmux || return 1' linkers | grep -Fc 'link_tmux || return 1') -eq 3 ]] || fail "tmux must be linked on FreeBSD, Arch, and Termux"
grep -Fq '[ -n "$PREFIX" ] && [ -x "$PREFIX/bin/zsh" ]' config/tmux/tmux.conf || fail "tmux must select Termux's Zsh path"
grep -Fq 'XDG_CONFIG_HOME:-$HOME/.config}/tmux/copy.sh' config/tmux/tmux.conf || fail "tmux clipboard helper must use XDG_CONFIG_HOME"
grep -Fxq 'tmux' packages/termux/core.txt || fail "Termux tmux package is missing"
grep -FRq '[[ "$CONFIG_HOME" == /* ]] || CONFIG_HOME="$HOME/.config"' linkers || fail "Installer must normalize XDG_CONFIG_HOME"
grep -FRq '# BEGIN dotfiles: Bash login shell' linkers || fail "Bash login shells must load .bashrc"
grep -FRq 'prepare_tool_config_dir "$source_dir" "$dest_dir" "$source_dir" || return 1' linkers || fail "tmux must not write through an unmanaged config symlink"
grep -FRq 'Skipping standalone Vim configuration; Vim is not installed' linkers || fail "Termux must skip the uninstalled standalone Vim config"
grep -FRq 'local dest_dir="$CONFIG_HOME/vim"' linkers || fail "Standalone Vim must use the XDG config directory"
grep -FRq 'link_dot "$source_dir" "$dest_dir"' linkers || fail "Standalone Vim config must link into XDG"
grep -Fq 'XDG_STATE_HOME' config/vim/vimrc || fail "Vim persistent data must respect XDG_STATE_HOME"
grep -Fq "let &undodir = s:vim_state_dir . '/undo'" config/vim/vimrc || fail "Vim undo files must live under XDG state"
! grep -Fq 'HOME/.vim/' config/vim/vimrc || fail "Vim config must not store persistent data in ~/.vim"
grep -Fq 'PROJECTS_DIR="$HOME/Projects"' config/tools/environment/shared.sh || fail "Shared shells must prefer the existing Projects directory"
grep -Fq 'set -gx PROJECTS_DIR "$HOME/Projects"' config/tools/environment/fish.fish || fail "Fish must prefer the existing Projects directory"
grep -Fq 'alias yap="${PROJECTS_DIR:-$HOME/Projects}/yap/bin/yap"' config/tools/yap/shared.sh || fail "YAP alias must use PROJECTS_DIR"
grep -Fq 'alias y="${PROJECTS_DIR:-$HOME/Projects}/yap/bin/yap"' config/tools/yap/shared.sh || fail "YAP shortcut must use PROJECTS_DIR"
grep -Fq 'abbr --add yap "$PROJECTS_DIR/yap/bin/yap"' config/tools/yap/fish.fish || fail "Fish YAP abbreviation must use PROJECTS_DIR"
grep -Fq 'abbr --add y "$PROJECTS_DIR/yap/bin/yap"' config/tools/yap/fish.fish || fail "Fish YAP shortcut must use PROJECTS_DIR"
grep -Fq 'vim.env.PROJECTS_DIR ~= ""' config/nvim/lua/plugins/yap.lua || fail "Neovim YAP must use the shared PROJECTS_DIR and handle an empty value"
grep -Fq 'freellmapi/docker-compose.yml' config/tools/docker/shared.sh || fail "Docker helper must use the shared projects directory"
grep -Fq 'freellmapi/docker-compose.yml' config/tools/docker/fish.fish || fail "Fish Docker helper must use the shared projects directory"
grep -Fq 'Bash, Fish, and Zsh configuration' config/termux/README.md || fail "Termux documentation must include Zsh"
[[ ! -e config/fish/conf.d/environment.fish ]] || fail "Fish environment must have a single tool-owned loader"
[[ ! -e config/fish/conf.d/launcher-material-fzf.fish ]] || fail "Legacy Fish FZF palette must not override Minmax defaults"
[[ ! -e config/fish/conf.d/launcher-material-lazygit.fish ]] || fail "Stale Termux-only lazygit path must not load globally"
[[ ! -e config/zsh/prompt.zsh ]] || fail "Zsh prompt setup must have one tool-owned implementation"
[[ ! -e config/vim/.netrwhist ]] || fail "Generated netrw history must not be tracked"
[[ ! -d config/vim/undo || -z "$(find config/vim/undo -type f -print -quit)" ]] || fail "Generated Vim undo files must not be tracked"
for tool in bat btop cargo docker environment fastfetch fd fzf git lazygit lsd neovim packages ripgrep starship termux visuals yap zoxide; do
	[[ -d "config/tools/$tool" ]] || fail "Missing central tool directory: $tool"
done

# Tool configuration must have one canonical home, not shell-specific copies
# or top-level compatibility symlinks.
[[ ! -e config/bash/git ]] || fail "Git must not be stored under config/bash"
[[ -f config/git/config ]] || fail "Canonical Git config must live in config/git/config"
grep -Fq 'ln -s -- "$dest_dir/config.local" "$HOME/.gitconfig"' linkers/tools.sh || fail "Git linker must expose the untracked machine-local config to Git global commands"
! grep -Eq '^\[(user|credential)( |\])' config/git/config || fail "Personal identity and credential helpers must not be tracked in shared Git defaults"
grep -FRq 'local source_dir="$CONFIG_DIR/git"' linkers || fail "Git config linker must use config/git"
grep -FRq 'mv -- "$HOME/.gitconfig" "$dest_dir/config.local"' linkers || fail "Git linker must migrate the old home config safely"
grep -FRq 'delta --version' linkers || fail "Git linker must validate the Delta executable before enabling it"
grep -FRq 'git config --file "$dest_dir/config.local" core.pager delta' linkers || fail "Git linker must configure the verified Git Delta pager"
grep -FRq 'git-delta' packages || fail "Git Delta package must be included in supported package manifests"
grep -FRq 'local source_path="$CONFIG_DIR/tools"' linkers || fail "Git shell adapters must remain under the shared tool integration tree"
[[ ! -e config/bash/git/setup ]] || fail "Obsolete Bash Git setup wrapper must be removed"
for legacy in bat fastfetch lsd; do
	[[ ! -e "config/$legacy" && ! -L "config/$legacy" ]] || fail "Duplicate config/$legacy path must be removed"
done
grep -Fq 'Each CLI tool owns exactly one directory here' config/tools/README.md || fail "Canonical tool ownership must be documented"
grep -Fq 'There are no' config/tools/README.md || fail "Legacy compatibility paths must be documented as removed"
grep -Fq 'zsh-autosuggestions' config/zsh/plugins.zsh || fail "Portable Zsh autosuggestions fallback is missing"
grep -Fq 'zsh-syntax-highlighting' config/zsh/plugins.zsh || fail "Portable Zsh syntax-highlighting fallback is missing"

grep -Fq '[PLATFORMS.md](PLATFORMS.md)' README.md || fail "README must link the canonical root platform matrix"
grep -Fq 'repository-root' docs/PLATFORMS.md || fail "legacy docs platform path must point to the canonical matrix"
grep -Fq -- '--compositor i3|hyprland' lib/installer/commands.sh || fail "Arch compositor selection must be documented in help"
grep -Fq 'installer_ui_stage_plan' lib/installer/main.sh || fail "Installer must precompute optional stage counts"

pass "Platform package and dotfile manifests"

python3 - <<'PY'
import json
import plistlib
import re
import tomllib
from pathlib import Path

root = Path(".")

def read(path):
    if path == "utils/installs":
        return "\\n".join(p.read_text() for p in sorted((root / "installers").glob("*.sh")))
    if path == "utils/packages":
        manifests = "\\n".join(p.read_text() for p in sorted((root / "packages").rglob("*.txt")))
        return manifests + "\\n" + (root / path).read_text()
    if path == "utils/symlinks":
        return "\\n".join(p.read_text() for p in sorted((root / "linkers").glob("*.sh")))
    if path == "utils/ui":
        return "\n".join(p.read_text() for p in sorted((root / "ui").glob("*.sh")))
    return (root / path).read_text()

def parse_jsonc(path):
    source = read(path)
    source = re.sub(r"(?m)^ *//.*$", "", source)
    return json.loads(source)

kitty = read("config/kitty/minmax-phosphor.conf")
for value in ("background            #151822", "foreground            #C6CAD8",
              "color2  #91DF79", "color10 #D7E9C3", "color3  #F2AD72"):
    if value not in kitty:
        raise SystemExit(f"Kitty MinMax palette is missing: {value}")

tmux = read("config/tmux/tmux.conf")
for value in ("fg=#B8E49B", "fg=#151822", "bg=#D7E9C3", "fg=#E58D91"):
    if value not in tmux:
        raise SystemExit(f"tmux MinMax palette is missing: {value}")

fzf = read("config/tools/fzf/defaults")
for value in ("fg:#C6CAD8,bg:#151822", "fg+:#D7E9C3,bg+:#3A4057",
              "prompt:bold:#91DF79", "pointer:bold:#BDA7F2",
              "marker:bold:#E58D91", "spinner:#8DBCF0"):
    if value not in fzf:
        raise SystemExit(f"FZF MinMax palette is missing: {value}")

canonical_palette = tomllib.loads(read("config/theme/minmax-phosphor/colors.toml"))
expected_canonical = {
    "background": "#151822", "foreground": "#C6CAD8", "bright": "#D7E9C3",
    "signature": "#B8E49B", "mid": "#91DF79", "dim": "#789B78",
    "muted": "#536B5B", "accent": "#F2AD72", "accent_bright": "#E8D58E",
    "red": "#E58D91", "cyan": "#83D9D0", "blue": "#8DBCF0", "violet": "#BDA7F2",
}
for key, value in expected_canonical.items():
    if canonical_palette.get(key) != value:
        raise SystemExit(f"Canonical MinMax palette mismatch: {key}")

vim_theme = read("config/vim/colors/minmax-phosphor.vim")
for value in ("guifg=#C6CAD8 guibg=#151822", "guifg=#62677F gui=italic",
              "guifg=#83D9D0 gui=bold", "guifg=#E58D91"):
    if value not in vim_theme:
        raise SystemExit(f"Vim MinMax palette is missing: {value}")

cliamp = tomllib.loads(read("config/cliamp/themes/minmax-phosphor.toml"))
expected_cliamp = {
    "bg": "#151822", "fg": "#B8E49B", "bright_fg": "#D7E9C3",
    "green": "#91DF79", "accent": "#F2AD72", "yellow": "#E8D58E", "red": "#E58D91",
}
for key, value in expected_cliamp.items():
    if cliamp.get(key) != value:
        raise SystemExit(f"CLIAMP MinMax palette mismatch: {key}")

starship = tomllib.loads(read("config/tools/starship/starship.toml"))
expected_starship = {
    "green": "#B8E49B", "cyan": "#83D9D0", "blue": "#8DBCF0",
    "amber": "#F2AD72", "orange": "#E8D58E", "red": "#E58D91",
    "purple": "#BDA7F2", "muted": "#777D99",
}
for key, value in expected_starship.items():
    if starship.get("palettes", {}).get("minmax", {}).get(key) != value:
        raise SystemExit(f"Starship MinMax palette mismatch: {key}")

bat = plistlib.loads((root / "config/tools/bat/config/themes/Minmax-Phosphor.tmTheme").read_bytes())
bat_settings = bat["settings"][0]["settings"]
for key, value in {"background": "#151822", "foreground": "#C6CAD8",
                   "caret": "#D7E9C3", "selection": "#3A4057"}.items():
    if bat_settings.get(key) != value:
        raise SystemExit(f"Bat MinMax palette mismatch: {key}")

for path in ("config/tools/fastfetch/config/config.jsonc",
             "config/tools/fastfetch/config/config.termux.jsonc"):
    parse_jsonc(path)
fastfetch = parse_jsonc("config/tools/fastfetch/config/config.jsonc")
if fastfetch.get("display", {}).get("color", {}).get("keys") != "#B8E49B":
    raise SystemExit("Fastfetch must use the current MinMax phosphor foreground")
termux_fastfetch = parse_jsonc("config/tools/fastfetch/config/config.termux.jsonc")
for name, config in (("desktop", fastfetch), ("Termux", termux_fastfetch)):
    logo = config.get("logo", {})
    if logo.get("type") != "file":
        raise SystemExit(f"{name} Fastfetch must use the shared text logo parser")
    if logo.get("source") != "$XDG_CONFIG_HOME/fastfetch/logo.txt":
        raise SystemExit(f"{name} Fastfetch must use the shared logo.txt")
    if logo.get("position") != "top":
        raise SystemExit(f"{name} Fastfetch logo must sit above its information")
logo_text = read("config/tools/fastfetch/config/logo.txt")
if not logo_text.startswith("$1") or "\x1b" in logo_text:
    raise SystemExit("Fastfetch logo.txt must use portable Fastfetch color placeholders")
centerer = read("config/tools/fastfetch/shared.sh")
for required in ('--pipe true --logo none --key-width 0', 'render.awk', '[ ! -t 1 ]'):
    if required not in centerer:
        raise SystemExit(f"Fastfetch centered renderer is missing: {required}")
if "stty" in centerer or "--pipe false" in centerer:
    raise SystemExit("Fastfetch wrapper must not use cursor-sensitive terminal rendering")
renderer = read("config/tools/fastfetch/render.awk")
for required in ("38;2;184;228;155", "38;2;198;202;216", "logo_width", "info_width"):
    if required not in renderer:
        raise SystemExit(f"Fastfetch MinMax renderer is missing: {required}")

pc_lock = json.loads(read("config/nvim/lazy-lock.json"))
termux_lock = json.loads(read("config/nvim-termux/lazy-lock.json"))
pc_minmax = pc_lock.get("minmax.nvim", {}).get("commit")
termux_minmax = termux_lock.get("minmax.nvim", {}).get("commit")
if not pc_minmax or pc_minmax != termux_minmax:
    raise SystemExit("PC and Termux must pin the same MinMax.nvim revision")

if "nvim-0.12" not in read("config/nvim/init.lua"):
    raise SystemExit("PC Neovim must enforce the supported API baseline")
if "nvim-0.12" not in read("config/nvim-termux/lua/soul/init.lua"):
    raise SystemExit("Termux Neovim must enforce the supported API baseline")
telescope = read("config/nvim/lua/plugins/telescope.lua")
extras = read("config/nvim/lua/plugins/extras.lua")
if telescope.count('"nvim-telescope/telescope-fzf-native.nvim"') != 1:
    raise SystemExit("Telescope FZF native must have one canonical plugin declaration")
if 'vim.uv.os_uname().sysname == "FreeBSD"' not in telescope or 'make = "gmake"' not in telescope:
    raise SystemExit("Telescope FZF native must require GNU Make on FreeBSD")
if 'vim.fn.system({ make, "-C", plugin.dir })' not in telescope:
    raise SystemExit("Telescope FZF native must build from its plugin directory")
if "ensure_freebsd_gmake" not in read("utils/installs"):
    raise SystemExit("FreeBSD installer must install GNU Make before Neovim plugin synchronization")
if "alsa-plugins" not in read("utils/packages"):
    raise SystemExit("FreeBSD package manifest must include CLIAMP OSS ALSA output support")
cliamp_installer = read("utils/installs")
for required in ('local version="v2.2.0"', "//go:build freebsd", "patch_freebsd_go_fallback_tags", "go build -trimpath", "for dependency in alsa-lib alsa-plugins flac libogg libvorbis mpg123"):
    if required not in cliamp_installer:
        raise SystemExit(f"FreeBSD CLIAMP builder is missing: {required}")
if 'pcall(telescope.load_extension, "fzf")' not in telescope:
    raise SystemExit("Missing Telescope FZF native must not abort Neovim startup")
if '"nvim-telescope/telescope-fzf-native.nvim"' in extras:
    raise SystemExit("Telescope FZF native must not be declared a second time in extras")

if "saghen/blink.cmp" not in read("config/nvim/lua/plugins/completion.lua"):
    raise SystemExit("PC Neovim must use Blink.cmp")
if "nvim-cmp" in read("config/nvim/lua/plugins/completion.lua"):
    raise SystemExit("PC Neovim must not retain nvim-cmp")
if "soulz3r/minmax.nvim" not in read("config/nvim-termux/lua/soul/plugins/minmax.lua"):
    raise SystemExit("Termux Neovim must load MinMax.nvim")
if 'tab = "→ "' not in read("config/nvim-termux/lua/soul/core/options.lua"):
    raise SystemExit("Termux Neovim must visibly render tab characters")
if "messagesopt" not in read("config/nvim-termux/lua/soul/ui/ui2.lua"):
    raise SystemExit("Termux UI2 must use the Neovim 0.13 messagesopt timeout")
if "messagesopt" not in read("config/nvim/lua/ui/ui2.lua"):
    raise SystemExit("PC UI2 must use the Neovim 0.13 messagesopt timeout")
if (root / "config/nvim/lua/ui/colors.lua").exists():
    raise SystemExit("Dotfiles must not duplicate MinMax.nvim highlight ownership")

common = read("utils/common")
ui = read("utils/ui")
installer = read("install")
if "ui_header()" not in ui or "ui_stage()" not in ui or "ui_kv()" not in ui or "ui_failure_prompt()" not in ui:
    raise SystemExit("Installer UI must expose its focused presentation modules")
if "installer_main" not in installer or "show_help" not in read("lib/installer/commands.sh"):
    raise SystemExit("Installer entrypoint must dispatch the application and provide CLI help")
if 'source "$PROJECT_ROOT/utils/ui"' not in installer or "ui_menu" not in read("lib/installer/main.sh"):
    raise SystemExit("Installer must load the shared UI façade and interactive menu")
if "UI_INTERACTIVE" not in ui or "stty size" not in ui or "ui_transition()" not in ui:
    raise SystemExit("Installer UI must support terminal detection and explicit state transitions")
if chr(27) in ui:
    raise SystemExit("Installer UI core must not emit terminal escape sequences")
print("PASS current MinMax palette, Neovim platform configs, and installer UI")
PY

# Exercise the user-facing installer preview with a supported mocked profile.
preview="$(mktemp)"
trap 'rm -f -- "$preview"' EXIT
NO_COLOR=1 TERMUX_VERSION=test PREFIX=/tmp ./install --dry-run >"$preview" || fail "installer dry-run"
grep -Fq "Plan" "$preview" || fail "installer preview heading"
grep -Fq "Dry run complete" "$preview" || fail "installer preview must clearly state that it made no changes"
if grep -q "$(printf '\033')" "$preview"; then fail "NO_COLOR must suppress ANSI escape sequences"; fi
grep -Fq 'repair' lib/installer/commands.sh || fail "installer repair option is missing"
grep -Fq -- "--check" lib/installer/commands.sh || fail "installer diagnostics option is missing"
grep -Fq -- "--dry-run" lib/installer/commands.sh || fail "installer preview option is missing"

pass "Current palette and Neovim configuration checks"