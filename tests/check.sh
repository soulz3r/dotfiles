#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "$BASH_SOURCE")/.." && pwd)"
cd "$ROOT"

pass() { printf 'PASS %s\n' "$*"; }
fail() { printf 'FAIL %s\n' "$*" >&2; exit 1; }

for script in install debug tests/freebsd-installer.sh tests/freebsd-package-catalogue.sh tests/termux-smoke.sh tests/xdg-paths.sh; do
	bash -n "$script" || fail "Bash syntax: $script"
done

for dir in config/bash config/zplay utils config/launcher/bin config/launcher/lib config/hypr/scripts; do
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

bash tests/freebsd-installer.sh || fail "FreeBSD installer regression tests"
bash tests/termux-smoke.sh || fail "Termux installer regression tests"
bash tests/xdg-paths.sh || fail "XDG path normalization tests"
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

for required in bash zsh zsh-completions git git-delta kitty tmux xclip fastfetch llvm19 neovim; do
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
grep -Fq 'install_freebsd_packages' utils/installs || fail "FreeBSD package installer is missing"
grep -Fq 'pkg search -U -S name -e "$package"' utils/installs || fail "FreeBSD package detection must match package names without version suffixes"
grep -Fq 'pkg install -U -n -y "$package"' utils/installs || fail "FreeBSD installer must preflight package dependencies without refreshing the catalogue repeatedly"
grep -Fq 'linux_base-rl9' utils/installs || fail "FreeBSD installer must detect unsupported Linux compatibility dependencies"
grep -Fq 'retrying packages separately so one failure cannot block the rest' utils/installs || fail "FreeBSD installer must retry package failures individually"
grep -Fq 'install_maple_font_freebsd || package_failures=1' utils/installs || fail "FreeBSD font setup must run independently of package installation failures"
grep -Fq 'doas pkg "$@"' config/tools/packages/shared.sh || fail "FreeBSD package helpers must use doas when needed"
grep -Fq 'set __pkg_command "doas pkg"' config/tools/packages/fish.fish || fail "FreeBSD Fish package abbreviations must use doas"
grep -Fq 'link_zsh' utils/symlinks || fail "Cross-platform Zsh linking is missing"
grep -Fq 'link_nvim' utils/symlinks || fail "Cross-platform Neovim linking is missing"
[[ $(grep -Fc 'link_nvim || return 1' utils/symlinks) -eq 3 ]] || fail "Neovim must be linked on FreeBSD, Arch, and Termux"
grep -Fq 'link_tools' utils/symlinks || fail "Shared tool tree linking is missing"
grep -Fq 'link_git' utils/symlinks || fail "Git tool config linking is missing"
grep -Fq 'link_lsd' utils/symlinks || fail "LSD tool config linking is missing"
grep -Fq 'link_starship' utils/symlinks || fail "Starship tool config linking is missing"
grep -Fq 'prepare_tool_config_dir' utils/symlinks || fail "Legacy whole-directory tool links are not migrated safely"
grep -Fq 'prepare_tool_config_dir "$source_dir" "$dest_dir" "$CONFIG_DIR/bat"' utils/symlinks || fail "Legacy bat directory links are not migrated safely"
grep -Fq 'state_home="$HOME/.local/state"' utils/symlinks || fail "Zsh state directory must fall back to the XDG default"
grep -Fq 'cache_home="$HOME/.cache"' utils/symlinks || fail "Zsh cache directory must fall back to the XDG default"
grep -Fq '[[ "$CONFIG_HOME" == /* ]] || CONFIG_HOME="$HOME/.config"' utils/symlinks || fail "Installer must reject relative XDG_CONFIG_HOME values"
grep -Fq 'case "${XDG_CONFIG_HOME:-}" in /*)' config/tools/environment/shared.sh || fail "POSIX shell environment must normalize XDG_CONFIG_HOME"
grep -Fq "string match -rq '^/'" config/tools/environment/fish.fish || fail "Fish environment must reject relative XDG paths"
grep -Fq '== /* ]] || export XDG_CONFIG_HOME' config/zsh/system.zshenv || fail "System Zsh startup must normalize XDG_CONFIG_HOME"
grep -Fq 'link_tmux' utils/symlinks || fail "tmux config linking is missing"
grep -Fq '"$source_dir/logo.txt" "$dest_dir/logo.txt"' utils/symlinks || fail "Fastfetch ASCII logo linking is missing"
grep -Fq '$XDG_CONFIG_HOME/fastfetch/logo.txt' config/tools/fastfetch/config/config.jsonc || fail "Fastfetch ASCII logo source is missing"
grep -Fq '"type": "os"' config/tools/fastfetch/config/config.jsonc || fail "Fastfetch native OS module is missing"
grep -Fq '"keys": "#B8E49B"' config/tools/fastfetch/config/config.jsonc || fail "Fastfetch keys must use Minmax Phosphor"
! grep -Eq '"(magenta|blue)"' config/tools/fastfetch/config/config.jsonc || fail "Fastfetch must not use the old blue/magenta palette"
grep -Fq '"type": "file-raw"' config/tools/fastfetch/config/config.termux.jsonc || fail "Termux Fastfetch must use the raw-text logo backend"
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
grep -Fq 'bash/bashrc' utils/symlinks || fail "Bash startup must point to the XDG bashrc"
[[ ! -e config/bash/main ]] || fail "Obsolete Bash main loader must be removed"
[[ $(grep -Fc 'link_bash || return 1' utils/symlinks) -eq 3 ]] || fail "Bash must be linked on FreeBSD, Arch, and Termux"
python3 -c 'from pathlib import Path; s=Path("install").read_text(); d=s.split("if (($# == 0)); then", 1)[1].split("\n\tfi", 1)[0]; assert "Configuration linking" in d and "run_stage" in d and "link" in d' || fail "Running ./install without arguments must link shell configuration"
bash tests/bash-linking.sh || fail "Bash XDG linking and startup"
bash tests/vim-tmux-xdg.sh || fail "Vim and tmux XDG startup/state"
grep -Fq 'for module in "$DOTFILES_TOOLS_DIR"/*/zsh.zsh(N)' config/zsh/.zshrc || fail "Zsh must load Zsh tool adapters"
grep -Fq '/*/fish*.fish' config/fish/conf.d/tools.fish || fail "Fish must load tool-owned Fish adapters"
[[ $(grep -Fc 'link_zsh || return 1' utils/symlinks) -eq 3 ]] || fail "Zsh must be linked on FreeBSD, Arch, and Termux"
grep -Fq 'freebsd) system_target="/usr/local/etc/zshenv"' utils/symlinks || fail "FreeBSD Zsh system startup path is missing"
grep -Fq 'arch) system_target="/etc/zshenv"' utils/symlinks || fail "Arch Zsh system startup path is missing"
grep -Fq 'termux) system_target="${PREFIX:-/data/data/com.termux/files/usr}/etc/zshenv"' utils/symlinks || fail "Termux Zsh system startup path is missing"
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
[[ $(grep -Fc 'link_tmux || return 1' utils/symlinks) -eq 3 ]] || fail "tmux must be linked on FreeBSD, Arch, and Termux"
grep -Fq '[ -n "$PREFIX" ] && [ -x "$PREFIX/bin/zsh" ]' config/tmux/tmux.conf || fail "tmux must select Termux's Zsh path"
grep -Fq 'XDG_CONFIG_HOME:-$HOME/.config}/tmux/copy.sh' config/tmux/tmux.conf || fail "tmux clipboard helper must use XDG_CONFIG_HOME"
grep -A 8 '^TERMUX_PACKAGES=' utils/packages | grep -Fq 'tmux' || fail "Termux tmux package is missing"
grep -Fq '[[ "$CONFIG_HOME" == /* ]] || CONFIG_HOME="$HOME/.config"' utils/symlinks || fail "Installer must normalize XDG_CONFIG_HOME"
grep -Fq '# BEGIN dotfiles: Bash login shell' utils/symlinks || fail "Bash login shells must load .bashrc"
grep -Fq 'prepare_tool_config_dir "$source_dir" "$dest_dir" "$source_dir" || return 1' utils/symlinks || fail "tmux must not write through an unmanaged config symlink"
grep -Fq 'Skipping standalone Vim configuration; Vim is not installed' utils/symlinks || fail "Termux must skip the uninstalled standalone Vim config"
grep -Fq 'local dest_dir="$CONFIG_HOME/vim"' utils/symlinks || fail "Standalone Vim must use the XDG config directory"
grep -Fq 'link_dot "$source_dir" "$dest_dir"' utils/symlinks || fail "Standalone Vim config must link into XDG"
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
for tool in bat cargo docker environment fastfetch fd fzf git lsd neovim packages ripgrep starship termux visuals yap zoxide; do
	[[ -d "config/tools/$tool" ]] || fail "Missing central tool directory: $tool"
done

# Tool configuration must have one canonical home, not shell-specific copies
# or top-level compatibility symlinks.
[[ ! -e config/bash/git ]] || fail "Git must not be stored under config/bash"
[[ -f config/git/config ]] || fail "Canonical Git config must live in config/git/config"
grep -Fq 'path = config.local' config/git/config || fail "Git must include the untracked machine-local config"
grep -Fq 'local source_dir="$CONFIG_DIR/git"' utils/symlinks || fail "Git config linker must use config/git"
grep -Fq 'mv -- "$HOME/.gitconfig" "$dest_dir/config.local"' utils/symlinks || fail "Git linker must migrate the old home config safely"
grep -Fq 'delta --version' utils/symlinks || fail "Git linker must validate the Delta executable before enabling it"
grep -Fq 'git config --file "$dest_dir/config.local" core.pager delta' utils/symlinks || fail "Git linker must configure the verified Git Delta pager"
grep -Fq 'git-delta' utils/packages || fail "Git Delta package must be included in supported package manifests"
grep -Fq 'local source_path="$CONFIG_DIR/tools"' utils/symlinks || fail "Git shell adapters must remain under the shared tool integration tree"
[[ ! -e config/bash/git/setup ]] || fail "Obsolete Bash Git setup wrapper must be removed"
for legacy in bat fastfetch lsd; do
	[[ ! -e "config/$legacy" && ! -L "config/$legacy" ]] || fail "Duplicate config/$legacy path must be removed"
done
grep -Fq 'Each CLI tool owns exactly one directory here' config/tools/README.md || fail "Canonical tool ownership must be documented"
grep -Fq 'There are no' config/tools/README.md || fail "Legacy compatibility paths must be documented as removed"
grep -Fq 'zsh-autosuggestions' config/zsh/plugins.zsh || fail "Portable Zsh autosuggestions fallback is missing"
grep -Fq 'zsh-syntax-highlighting' config/zsh/plugins.zsh || fail "Portable Zsh syntax-highlighting fallback is missing"

pass "Platform package and dotfile manifests"

python3 - <<'PY'
import json
import tomllib
from pathlib import Path

root = Path(".")
launcher_init = (root / "config/launcher/integrations/hyprland/init.lua").read_text()
launcher_apps = json.loads((root / "config/launcher/config/apps.json").read_text())["applications"]
if 'SUPER + SHIFT + Q' not in launcher_init or 'launcherctl" sessions' not in launcher_init:
    raise SystemExit("Sessions menu keybinding is missing")
if not (root / "config/launcher/bin/sessions").is_file():
    raise SystemExit("Sessions menu script is missing")
palette = tomllib.loads((root / "config/theme/minmax-phosphor/colors.toml").read_text())
canonical = {
    "background": "#202A21",
    "black": "#090d08",
    "foreground": "#9acb78",
    "bright": "#c4e6a0",
    "mid": "#79a85b",
    "dim": "#58734a",
    "muted": "#344b32",
    "accent": "#d6a45d",
    "accent_bright": "#efc477",
    "string": "#b6bd78",
    "red": "#d97968",
    "bright_red": "#ef9888",
}
for key, value in canonical.items():
    if palette.get(key, "").lower() != value.lower():
        raise SystemExit(f"Canonical Minmax Phosphor color mismatch: {key}")
properties = {}

for line in (root / "config/termux/colors.properties").read_text().splitlines():
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    key, value = line.split("=", 1)
    properties[key.strip()] = value.strip()

mapping = {
    "background": "background",
    "foreground": "foreground",
    "cursor": "bright",
    "color0": "black",
    "color1": "red",
    "color2": "mid",
    "color3": "accent",
    "color4": "dim",
    "color5": "color5",
    "color6": "color6",
    "color7": "foreground",
    "color8": "muted",
    "color9": "bright_red",
    "color10": "bright",
    "color11": "accent_bright",
    "color12": "mid",
    "color13": "color13",
    "color14": "color14",
    "color15": "bright",
}

for termux_key, palette_key in mapping.items():
    actual = properties.get(termux_key)
    expected = palette.get(palette_key)
    if actual is None or actual.lower() != expected.lower():
        raise SystemExit(
            f"Termux palette mismatch: {termux_key}={actual!r}, "
            f"expected {expected!r} from {palette_key}"
        )

def strip_jsonc_comments(source):
    output = []
    in_string = False
    escaped = False
    index = 0

    while index < len(source):
        char = source[index]
        if in_string:
            output.append(char)
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
            index += 1
        elif char == '"':
            in_string = True
            output.append(char)
            index += 1
        elif source.startswith("//", index):
            while index < len(source) and source[index] != "\n":
                index += 1
        else:
            output.append(char)
            index += 1

    return "".join(output)

fastfetch = json.loads(
    strip_jsonc_comments((root / "config/tools/fastfetch/config/config.termux.jsonc").read_text())
)
logo = fastfetch.get("logo", {})

if logo.get("type") != "file-raw":
    raise SystemExit("Termux Fastfetch must use the raw-text logo backend")
if logo.get("source") != "~/.config/fastfetch/logo-termux.txt":
    raise SystemExit("Termux Fastfetch must use the platform-specific XDG logo path")
if not (root / "config/tools/fastfetch/config/logo-termux.txt").is_file():
    raise SystemExit("Termux Fastfetch raw logo source is missing")

# Verify the Minmax Phosphor port is installed and selected by each app.
import plistlib

bat_theme = plistlib.loads((root / "config/tools/bat/config/themes/Minmax-Phosphor.tmTheme").read_bytes())
if bat_theme.get("name") != "Minmax Phosphor":
    raise SystemExit("bat theme is not named Minmax Phosphor")
bat_base = bat_theme["settings"][0]["settings"]
if bat_base.get("foreground") != "#9acb78" or bat_base.get("background") != "#202A21":
    raise SystemExit("bat base colors do not match Minmax Phosphor")

for path in ("config/tools/bat/shared.sh", "config/tools/environment/fish.fish"):
    if 'BAT_THEME "Minmax-Phosphor"' not in (root / path).read_text() and 'BAT_THEME="Minmax-Phosphor"' not in (root / path).read_text():
        raise SystemExit(f"bat theme is not selected in {path}")

fzf_defaults = (root / "config/tools/fzf/defaults").read_text()
for color in ("#9acb78", "#c4e6a0", "#344b32", "bg:#202A21", "gutter:#202A21"):
    if color not in fzf_defaults:
        raise SystemExit(f"Canonical FZF defaults are missing {color}")
if "gutter:-1" in fzf_defaults:
    raise SystemExit("Canonical FZF gutter must use the opaque Minmax background")

for path in ("config/tools/fzf/shared.sh", "config/tools/fzf/fish.fish"):
    if "tools/fzf/defaults" not in (root / path).read_text():
        raise SystemExit(f"FZF shell adapter does not read the shared defaults file: {path}")

for path in ("config/launcher/config/fzf/theme.sh", "config/zplay/zplay"):
    source = (root / path).read_text()
    if "dotfiles/tools/fzf/defaults" not in source or "FZF_DEFAULT_OPTS" not in source:
        raise SystemExit(f"{path} must load the canonical FZF defaults")
    if "--color=" in source:
        raise SystemExit(f"{path} must not duplicate the canonical FZF color palette")

launcherctl = (root / "config/launcher/bin/launcherctl").read_text()
launcher_kitty = (root / "config/launcher/kitty.conf").read_text()
kitty_config = (root / "config/kitty/kitty.conf").read_text()
if "map ctrl+/ send_text all \\x1f" not in kitty_config:
    raise SystemExit("Kitty must forward Ctrl+/ as Ctrl-_ for the Neovim Codex toggle")
launcher_fzf = (root / "config/launcher/config/fzf/theme.sh").read_text()
zplay = (root / "config/zplay/zplay").read_text()
if "--override background_opacity=1.0" not in launcherctl or "background_opacity=0.88" in launcherctl:
    raise SystemExit("Launcher Kitty window must be fully opaque")
if "background_opacity 1.0" not in launcher_kitty or "background_opacity 1.0" not in kitty_config:
    raise SystemExit("Launcher and main Kitty configurations must use opaque backgrounds")
if "gutter:#202A21" not in fzf_defaults or "gutter:-1" in fzf_defaults:
    raise SystemExit("Shared FZF defaults must use the opaque Minmax gutter")

preview = (root / "config/zplay/preview.sh").read_text()
if "38;2;196;230;160" not in preview or "38;2;214;164;93" not in preview or "1;36m" in preview:
    raise SystemExit("zplay preview does not use Minmax Phosphor ANSI colors")

waybar = (root / "config/waybar/style.css").read_text()
if "#c4e6a0" not in waybar or "#ffffff" in waybar:
    raise SystemExit("Waybar contains colors outside the Minmax Phosphor palette")
if "background-color: #202A21;" not in waybar:
    raise SystemExit("Waybar surface does not match the Neovim background")

hypr = (root / "config/hypr/modules/appearance.lua").read_text()
if "rgba(79a85bff)" not in hypr or "rgba(c4e6a0ff)" not in hypr or "rgba(58734a99)" not in hypr:
    raise SystemExit("Hyprland borders do not use Minmax Phosphor")

nvim_theme = (root / "config/nvim/lua/core/theme.lua").read_text()
if 'apply("minmax-phosphor")' not in nvim_theme:
    raise SystemExit("Neovim does not default to Minmax Phosphor")
if '{ name = "minmax-phosphor", repo = "soulz3r/minmax.nvim", priority = 1000 }' not in nvim_theme:
    raise SystemExit("Minmax must be registered with colorscheme priority")
if 'theme.name ~= "minmax-phosphor"' not in nvim_theme:
    raise SystemExit("Minmax must load eagerly before startup theme selection")
if "CVIMOpaqueSurfaces" in nvim_theme or "opaque_surfaces" in nvim_theme:
    raise SystemExit("Neovim must not override colorscheme-owned editor surface highlights")

ui_colors = (root / "config/nvim/lua/ui/colors.lua").read_text()
if "if is_unset(group)" not in ui_colors:
    raise SystemExit("Neovim UI fallbacks must preserve highlights supplied by the active colorscheme")

# Standalone Vim must use the native Minmax port, not a different colorscheme.
vimrc = (root / "config/vim/vimrc").read_text()
vim_theme = (root / "config/vim/colors/minmax-phosphor.vim").read_text()
if "colorscheme minmax-phosphor" not in vimrc:
    raise SystemExit("Standalone Vim does not default to Minmax Phosphor")
if "hi cStatement" not in vim_theme or "hi cppType" not in vim_theme:
    raise SystemExit("Vim Minmax colorscheme is missing C/C++ syntax groups")
for color in ("#202A21", "#090d08", "#9acb78", "#c4e6a0", "#79a85b",
              "#58734a", "#344b32", "#d6a45d", "#efc477",
              "#b6bd78", "#d97968"):
    if color.lower() not in vim_theme.lower():
        raise SystemExit(f"Vim Minmax colorscheme is missing palette color {color}")

# Other terminal tools must retain the same canonical palette mapping.
kitty = (root / "config/kitty/minmax-phosphor.conf").read_text()
starship = (root / "config/tools/starship/starship.toml").read_text()
launcher_yazi = (root / "config/launcher/yazi/theme.toml").read_text()
if "background #202A21" not in kitty or "tab_bar_background      #202A21" not in kitty or "foreground #9acb78" not in kitty:
    raise SystemExit("Kitty surface does not match the Neovim Minmax background")
if "#9acb78" not in starship or "#d97968" not in starship:
    raise SystemExit("Starship does not use Minmax Phosphor")
if "#202A21" not in launcher_yazi or "#9acb78" not in launcher_yazi:
    raise SystemExit("Launcher Yazi does not use Minmax Phosphor")
if 'inactive = { fg = "#58734a", bg = "#202A21" }' not in launcher_yazi or 'overall = { fg = "#9acb78", bg = "#202A21" }' not in launcher_yazi:
    raise SystemExit("Launcher Yazi panels must use the Neovim background")
if 'fg = "#202A21"' in launcher_yazi or 'fg = "#090d08"' not in launcher_yazi:
    raise SystemExit("Launcher Yazi accent text must use Minmax black (#090d08)")
cliamp = tomllib.loads((root / "config/cliamp/config.toml").read_text())
if cliamp.get("theme") != "minmax-phosphor":
    raise SystemExit("CLIamp does not select Minmax Phosphor")

print("PASS Minmax Phosphor application themes")
print("PASS Termux palette matches canonical Minmax Phosphor TOML")
print("PASS Termux Fastfetch JSONC and Chafa logo configuration")
PY

pass "Theme and Termux Fastfetch consistency"



python3 - <<'PY'
import tomllib
from pathlib import Path

root = Path(".")
config = tomllib.loads((root / "config/codex/config.toml").read_text())
if config.get("approval_policy") != "on-request":
    raise SystemExit("Codex must retain interactive approval")
if config.get("sandbox_mode") != "workspace-write":
    raise SystemExit("Codex must use workspace-write sandboxing")
if config.get("shell_environment_policy", {}).get("ignore_default_excludes") is not False:
    raise SystemExit("Codex environment secret filtering must remain enabled")

for skill in ("c-development", "terminal-tools", "dotfiles"):
    source = (root / "config/codex/skills" / skill / "SKILL.md").read_text()
    if not source.startswith("---\n") or "\nname: " not in source or "\ndescription: " not in source:
        raise SystemExit(f"Codex skill metadata is incomplete: {skill}")

rules = (root / "config/codex/rules/default.rules").read_text()
if "prefix_rule(" not in rules or 'decision = "prompt"' not in rules:
    raise SystemExit("Codex destructive-command rules are missing")

print("PASS Codex TOML, skills, and command rules")
PY

bash tests/codex-linking.sh || fail "Codex linking and state-preservation tests"
pass "Codex config and linking"

grep -Fq 'pkg install -U -n -y "$package"' utils/installs || fail "FreeBSD dependency checks must not refresh the repository for every package"
grep -Fq 'pkg install -U -y "${safe_packages[@]}"' utils/installs || fail "FreeBSD batch install must reuse the refreshed repository catalogue"
grep -Fq 'llvm19 cmake gmake ninja pkgconf tree-sitter-cli' utils/packages || fail "FreeBSD package list must not request the unrelated fmt development library"
grep -Fq 'zsh-completions zsh-syntax-highlighting bash-completion zoxide starship shfmt' utils/packages || fail "FreeBSD package list must include shfmt for shell formatting"

grep -Fq 'vim kitty tmux xclip fastfetch fzf ripgrep fd bat yazi lazygit' utils/packages || fail "FreeBSD package list must include the native Kitty package"
grep -Fq 'include kitty-${KITTY_OS}.conf' config/kitty/kitty.conf || fail "Kitty must select an OS-specific configuration fragment"
grep -Fq 'custom_shaders phosphor-motion' config/kitty/kitty-linux.conf || fail "Linux Kitty config must retain the phosphor shader"
if grep -Fq 'custom_shaders' config/kitty/kitty-bsd.conf; then fail "FreeBSD Kitty config must not require the optional custom shader build"; fi
# Duplicate installer assertion is covered by the check near the top of this file.
bash tests/bash-linking.sh || fail "Bash XDG linking and startup"
grep -Fq 'for module in "$DOTFILES_TOOLS_DIR"/*/zsh.zsh(N)' config/zsh/.zshrc || fail "Zsh must load Zsh tool adapters"
grep -Fq '/*/fish*.fish' config/fish/conf.d/tools.fish || fail "Fish must load tool-owned Fish adapters"
[[ $(grep -Fc 'link_zsh || return 1' utils/symlinks) -eq 3 ]] || fail "Zsh must be linked on FreeBSD, Arch, and Termux"
grep -Fq 'freebsd) system_target="/usr/local/etc/zshenv"' utils/symlinks || fail "FreeBSD Zsh system startup path is missing"
grep -Fq 'arch) system_target="/etc/zshenv"' utils/symlinks || fail "Arch Zsh system startup path is missing"
grep -Fq 'termux) system_target="${PREFIX:-/data/data/com.termux/files/usr}/etc/zshenv"' utils/symlinks || fail "Termux Zsh system startup path is missing"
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
[[ $(grep -Fc 'link_tmux || return 1' utils/symlinks) -eq 3 ]] || fail "tmux must be linked on FreeBSD, Arch, and Termux"
grep -Fq '[ -n "$PREFIX" ] && [ -x "$PREFIX/bin/zsh" ]' config/tmux/tmux.conf || fail "tmux must select Termux's Zsh path"
grep -Fq 'XDG_CONFIG_HOME:-$HOME/.config}/tmux/copy.sh' config/tmux/tmux.conf || fail "tmux clipboard helper must use XDG_CONFIG_HOME"
grep -A 8 '^TERMUX_PACKAGES=' utils/packages | grep -Fq 'tmux' || fail "Termux tmux package is missing"
grep -Fq '[[ "$CONFIG_HOME" == /* ]] || CONFIG_HOME="$HOME/.config"' utils/symlinks || fail "Installer must normalize XDG_CONFIG_HOME"
grep -Fq '# BEGIN dotfiles: Bash login shell' utils/symlinks || fail "Bash login shells must load .bashrc"
grep -Fq 'prepare_tool_config_dir "$source_dir" "$dest_dir" "$source_dir" || return 1' utils/symlinks || fail "tmux must not write through an unmanaged config symlink"
grep -Fq 'Skipping standalone Vim configuration; Vim is not installed' utils/symlinks || fail "Termux must skip the uninstalled standalone Vim config"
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
for tool in bat cargo docker environment fastfetch fd fzf git lsd neovim packages ripgrep starship termux visuals yap zoxide; do
	[[ -d "config/tools/$tool" ]] || fail "Missing central tool directory: $tool"
done

# Tool configuration must have one canonical home, not shell-specific copies
# or top-level compatibility symlinks.
[[ ! -e config/bash/git ]] || fail "Git must not be stored under config/bash"
[[ -f config/git/config ]] || fail "Canonical Git config must live in config/git/config"
grep -Fq 'path = config.local' config/git/config || fail "Git must include the untracked machine-local config"
grep -Fq 'local source_dir="$CONFIG_DIR/git"' utils/symlinks || fail "Git config linker must use config/git"
grep -Fq 'mv -- "$HOME/.gitconfig" "$dest_dir/config.local"' utils/symlinks || fail "Git linker must migrate the old home config safely"
grep -Fq 'delta --version' utils/symlinks || fail "Git linker must validate the Delta executable before enabling it"
grep -Fq 'git config --file "$dest_dir/config.local" core.pager delta' utils/symlinks || fail "Git linker must configure the verified Git Delta pager"
grep -Fq 'git-delta' utils/packages || fail "Git Delta package must be included in supported package manifests"
grep -Fq 'local source_path="$CONFIG_DIR/tools"' utils/symlinks || fail "Git shell adapters must remain under the shared tool integration tree"
[[ ! -e config/bash/git/setup ]] || fail "Obsolete Bash Git setup wrapper must be removed"
for legacy in bat fastfetch lsd; do
	[[ ! -e "config/$legacy" && ! -L "config/$legacy" ]] || fail "Duplicate config/$legacy path must be removed"
done
grep -Fq 'Each CLI tool owns exactly one directory here' config/tools/README.md || fail "Canonical tool ownership must be documented"
grep -Fq 'There are no' config/tools/README.md || fail "Legacy compatibility paths must be documented as removed"
grep -Fq 'zsh-autosuggestions' config/zsh/plugins.zsh || fail "Portable Zsh autosuggestions fallback is missing"
grep -Fq 'zsh-syntax-highlighting' config/zsh/plugins.zsh || fail "Portable Zsh syntax-highlighting fallback is missing"

pass "Platform package and dotfile manifests"

python3 - <<'PY'
import json
import tomllib
from pathlib import Path

root = Path(".")
launcher_init = (root / "config/launcher/integrations/hyprland/init.lua").read_text()
launcher_apps = json.loads((root / "config/launcher/config/apps.json").read_text())["applications"]
if 'SUPER + SHIFT + Q' not in launcher_init or 'launcherctl" sessions' not in launcher_init:
    raise SystemExit("Sessions menu keybinding is missing")
if not (root / "config/launcher/bin/sessions").is_file():
    raise SystemExit("Sessions menu script is missing")
palette = tomllib.loads((root / "config/theme/minmax-phosphor/colors.toml").read_text())
canonical = {
    "background": "#202A21",
    "black": "#090d08",
    "foreground": "#9acb78",
    "bright": "#c4e6a0",
    "mid": "#79a85b",
    "dim": "#58734a",
    "muted": "#344b32",
    "accent": "#d6a45d",
    "accent_bright": "#efc477",
    "string": "#b6bd78",
    "red": "#d97968",
    "bright_red": "#ef9888",
}
for key, value in canonical.items():
    if palette.get(key, "").lower() != value.lower():
        raise SystemExit(f"Canonical Minmax Phosphor color mismatch: {key}")
properties = {}

for line in (root / "config/termux/colors.properties").read_text().splitlines():
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    key, value = line.split("=", 1)
    properties[key.strip()] = value.strip()

mapping = {
    "background": "background",
    "foreground": "foreground",
    "cursor": "bright",
    "color0": "black",
    "color1": "red",
    "color2": "mid",
    "color3": "accent",
    "color4": "dim",
    "color5": "color5",
    "color6": "color6",
    "color7": "foreground",
    "color8": "muted",
    "color9": "bright_red",
    "color10": "bright",
    "color11": "accent_bright",
    "color12": "mid",
    "color13": "color13",
    "color14": "color14",
    "color15": "bright",
}

for termux_key, palette_key in mapping.items():
    actual = properties.get(termux_key)
    expected = palette.get(palette_key)
    if actual is None or actual.lower() != expected.lower():
        raise SystemExit(
            f"Termux palette mismatch: {termux_key}={actual!r}, "
            f"expected {expected!r} from {palette_key}"
        )

def strip_jsonc_comments(source):
    output = []
    in_string = False
    escaped = False
    index = 0

    while index < len(source):
        char = source[index]
        if in_string:
            output.append(char)
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
            index += 1
        elif char == '"':
            in_string = True
            output.append(char)
            index += 1
        elif source.startswith("//", index):
            while index < len(source) and source[index] != "\n":
                index += 1
        else:
            output.append(char)
            index += 1

    return "".join(output)

fastfetch = json.loads(
    strip_jsonc_comments((root / "config/tools/fastfetch/config/config.termux.jsonc").read_text())
)
logo = fastfetch.get("logo", {})

if logo.get("type") != "file-raw":
    raise SystemExit("Termux Fastfetch must use the raw-text logo backend")
if logo.get("source") != "~/.config/fastfetch/logo-termux.txt":
    raise SystemExit("Termux Fastfetch must use the platform-specific XDG logo path")
if not (root / "config/tools/fastfetch/config/logo-termux.txt").is_file():
    raise SystemExit("Termux Fastfetch raw logo source is missing")

# Verify the Minmax Phosphor port is installed and selected by each app.
import plistlib

bat_theme = plistlib.loads((root / "config/tools/bat/config/themes/Minmax-Phosphor.tmTheme").read_bytes())
if bat_theme.get("name") != "Minmax Phosphor":
    raise SystemExit("bat theme is not named Minmax Phosphor")
bat_base = bat_theme["settings"][0]["settings"]
if bat_base.get("foreground") != "#9acb78" or bat_base.get("background") != "#202A21":
    raise SystemExit("bat base colors do not match Minmax Phosphor")

for path in ("config/tools/bat/shared.sh", "config/tools/environment/fish.fish"):
    if 'BAT_THEME "Minmax-Phosphor"' not in (root / path).read_text() and 'BAT_THEME="Minmax-Phosphor"' not in (root / path).read_text():
        raise SystemExit(f"bat theme is not selected in {path}")

fzf_defaults = (root / "config/tools/fzf/defaults").read_text()
for color in ("#9acb78", "#c4e6a0", "#344b32", "bg:#202A21", "gutter:#202A21"):
    if color not in fzf_defaults:
        raise SystemExit(f"Canonical FZF defaults are missing {color}")
if "gutter:-1" in fzf_defaults:
    raise SystemExit("Canonical FZF gutter must use the opaque Minmax background")

for path in ("config/tools/fzf/shared.sh", "config/tools/fzf/fish.fish"):
    if "tools/fzf/defaults" not in (root / path).read_text():
        raise SystemExit(f"FZF shell adapter does not read the shared defaults file: {path}")

for path in ("config/launcher/config/fzf/theme.sh", "config/zplay/zplay"):
    source = (root / path).read_text()
    if "dotfiles/tools/fzf/defaults" not in source or "FZF_DEFAULT_OPTS" not in source:
        raise SystemExit(f"{path} must load the canonical FZF defaults")
    if "--color=" in source:
        raise SystemExit(f"{path} must not duplicate the canonical FZF color palette")

launcherctl = (root / "config/launcher/bin/launcherctl").read_text()
launcher_kitty = (root / "config/launcher/kitty.conf").read_text()
kitty_config = (root / "config/kitty/kitty.conf").read_text()
if "map ctrl+/ send_text all \\x1f" not in kitty_config:
    raise SystemExit("Kitty must forward Ctrl+/ as Ctrl-_ for the Neovim Codex toggle")
launcher_fzf = (root / "config/launcher/config/fzf/theme.sh").read_text()
zplay = (root / "config/zplay/zplay").read_text()
if "--override background_opacity=1.0" not in launcherctl or "background_opacity=0.88" in launcherctl:
    raise SystemExit("Launcher Kitty window must be fully opaque")
if "background_opacity 1.0" not in launcher_kitty or "background_opacity 1.0" not in kitty_config:
    raise SystemExit("Launcher and main Kitty configurations must use opaque backgrounds")
if "gutter:#202A21" not in fzf_defaults or "gutter:-1" in fzf_defaults:
    raise SystemExit("Shared FZF defaults must use the opaque Minmax gutter")

preview = (root / "config/zplay/preview.sh").read_text()
if "38;2;196;230;160" not in preview or "38;2;214;164;93" not in preview or "1;36m" in preview:
    raise SystemExit("zplay preview does not use Minmax Phosphor ANSI colors")

waybar = (root / "config/waybar/style.css").read_text()
if "#c4e6a0" not in waybar or "#ffffff" in waybar:
    raise SystemExit("Waybar contains colors outside the Minmax Phosphor palette")
if "background-color: #202A21;" not in waybar:
    raise SystemExit("Waybar surface does not match the Neovim background")

hypr = (root / "config/hypr/modules/appearance.lua").read_text()
if "rgba(79a85bff)" not in hypr or "rgba(c4e6a0ff)" not in hypr or "rgba(58734a99)" not in hypr:
    raise SystemExit("Hyprland borders do not use Minmax Phosphor")

nvim_theme = (root / "config/nvim/lua/core/theme.lua").read_text()
if 'apply("minmax-phosphor")' not in nvim_theme:
    raise SystemExit("Neovim does not default to Minmax Phosphor")
if '{ name = "minmax-phosphor", repo = "soulz3r/minmax.nvim", priority = 1000 }' not in nvim_theme:
    raise SystemExit("Minmax must be registered with colorscheme priority")
if 'theme.name ~= "minmax-phosphor"' not in nvim_theme:
    raise SystemExit("Minmax must load eagerly before startup theme selection")
if "CVIMOpaqueSurfaces" in nvim_theme or "opaque_surfaces" in nvim_theme:
    raise SystemExit("Neovim must not override colorscheme-owned editor surface highlights")

ui_colors = (root / "config/nvim/lua/ui/colors.lua").read_text()
if "if is_unset(group)" not in ui_colors:
    raise SystemExit("Neovim UI fallbacks must preserve highlights supplied by the active colorscheme")

# Standalone Vim must use the native Minmax port, not a different colorscheme.
vimrc = (root / "config/vim/vimrc").read_text()
vim_theme = (root / "config/vim/colors/minmax-phosphor.vim").read_text()
if "colorscheme minmax-phosphor" not in vimrc:
    raise SystemExit("Standalone Vim does not default to Minmax Phosphor")
if "hi cStatement" not in vim_theme or "hi cppType" not in vim_theme:
    raise SystemExit("Vim Minmax colorscheme is missing C/C++ syntax groups")
for color in ("#202A21", "#090d08", "#9acb78", "#c4e6a0", "#79a85b",
              "#58734a", "#344b32", "#d6a45d", "#efc477",
              "#b6bd78", "#d97968"):
    if color.lower() not in vim_theme.lower():
        raise SystemExit(f"Vim Minmax colorscheme is missing palette color {color}")

# Other terminal tools must retain the same canonical palette mapping.
kitty = (root / "config/kitty/minmax-phosphor.conf").read_text()
starship = (root / "config/tools/starship/starship.toml").read_text()
launcher_yazi = (root / "config/launcher/yazi/theme.toml").read_text()
if "background #202A21" not in kitty or "tab_bar_background      #202A21" not in kitty or "foreground #9acb78" not in kitty:
    raise SystemExit("Kitty surface does not match the Neovim Minmax background")
if "#9acb78" not in starship or "#d97968" not in starship:
    raise SystemExit("Starship does not use Minmax Phosphor")
if "#202A21" not in launcher_yazi or "#9acb78" not in launcher_yazi:
    raise SystemExit("Launcher Yazi does not use Minmax Phosphor")
if 'inactive = { fg = "#58734a", bg = "#202A21" }' not in launcher_yazi or 'overall = { fg = "#9acb78", bg = "#202A21" }' not in launcher_yazi:
    raise SystemExit("Launcher Yazi panels must use the Neovim background")
if 'fg = "#202A21"' in launcher_yazi or 'fg = "#090d08"' not in launcher_yazi:
    raise SystemExit("Launcher Yazi accent text must use Minmax black (#090d08)")
cliamp = tomllib.loads((root / "config/cliamp/config.toml").read_text())
if cliamp.get("theme") != "minmax-phosphor":
    raise SystemExit("CLIamp does not select Minmax Phosphor")

print("PASS Minmax Phosphor application themes")
print("PASS Termux palette matches canonical Minmax Phosphor TOML")
print("PASS Termux Fastfetch JSONC and Chafa logo configuration")
PY

pass "Theme and Termux Fastfetch consistency"



python3 - <<'PY'
import tomllib
from pathlib import Path

root = Path(".")
config = tomllib.loads((root / "config/codex/config.toml").read_text())
if config.get("approval_policy") != "on-request":
    raise SystemExit("Codex must retain interactive approval")
if config.get("sandbox_mode") != "workspace-write":
    raise SystemExit("Codex must use workspace-write sandboxing")
if config.get("shell_environment_policy", {}).get("ignore_default_excludes") is not False:
    raise SystemExit("Codex environment secret filtering must remain enabled")

for skill in ("c-development", "terminal-tools", "dotfiles"):
    source = (root / "config/codex/skills" / skill / "SKILL.md").read_text()
    if not source.startswith("---\n") or "\nname: " not in source or "\ndescription: " not in source:
        raise SystemExit(f"Codex skill metadata is incomplete: {skill}")

rules = (root / "config/codex/rules/default.rules").read_text()
if "prefix_rule(" not in rules or 'decision = "prompt"' not in rules:
    raise SystemExit("Codex destructive-command rules are missing")

print("PASS Codex TOML, skills, and command rules")
PY

bash tests/codex-linking.sh || fail "Codex linking and state-preservation tests"
pass "Codex config and linking"

grep -Fq 'pkg install -U -n -y "$package"' utils/installs || fail "FreeBSD dependency checks must not refresh the repository for every package"
grep -Fq 'pkg install -U -y "${safe_packages[@]}"' utils/installs || fail "FreeBSD batch install must reuse the refreshed repository catalogue"
grep -Fq 'llvm19 cmake gmake ninja pkgconf tree-sitter-cli' utils/packages || fail "FreeBSD package list must not request the unrelated fmt development library"
grep -Fq 'zsh-completions zsh-syntax-highlighting bash-completion zoxide starship shfmt' utils/packages || fail "FreeBSD package list must include shfmt for shell formatting"

grep -Fq 'vim kitty tmux xclip fastfetch fzf ripgrep fd bat yazi lazygit' utils/packages || fail "FreeBSD package list must include the native Kitty package"
grep -Fq 'include kitty-${KITTY_OS}.conf' config/kitty/kitty.conf || fail "Kitty must select an OS-specific configuration fragment"
grep -Fq 'custom_shaders phosphor-motion' config/kitty/kitty-linux.conf || fail "Linux Kitty config must retain the phosphor shader"
if grep -Fq 'custom_shaders' config/kitty/kitty-bsd.conf; then fail "FreeBSD Kitty config must not require the optional custom shader build"; fi
# Duplicate installer/shell checks are covered by the canonical assertions near the top of this file.
bash tests/bash-linking.sh || fail "Bash XDG linking and startup"
grep -Fq 'for module in "$DOTFILES_TOOLS_DIR"/*/zsh.zsh(N)' config/zsh/.zshrc || fail "Zsh must load Zsh tool adapters"
grep -Fq '/*/fish*.fish' config/fish/conf.d/tools.fish || fail "Fish must load tool-owned Fish adapters"
[[ $(grep -Fc 'link_zsh || return 1' utils/symlinks) -eq 3 ]] || fail "Zsh must be linked on FreeBSD, Arch, and Termux"
grep -Fq 'freebsd) system_target="/usr/local/etc/zshenv"' utils/symlinks || fail "FreeBSD Zsh system startup path is missing"
grep -Fq 'arch) system_target="/etc/zshenv"' utils/symlinks || fail "Arch Zsh system startup path is missing"
grep -Fq 'termux) system_target="${PREFIX:-/data/data/com.termux/files/usr}/etc/zshenv"' utils/symlinks || fail "Termux Zsh system startup path is missing"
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
[[ $(grep -Fc 'link_tmux || return 1' utils/symlinks) -eq 3 ]] || fail "tmux must be linked on FreeBSD, Arch, and Termux"
grep -Fq '[ -n "$PREFIX" ] && [ -x "$PREFIX/bin/zsh" ]' config/tmux/tmux.conf || fail "tmux must select Termux's Zsh path"
grep -Fq 'XDG_CONFIG_HOME:-$HOME/.config}/tmux/copy.sh' config/tmux/tmux.conf || fail "tmux clipboard helper must use XDG_CONFIG_HOME"
grep -A 8 '^TERMUX_PACKAGES=' utils/packages | grep -Fq 'tmux' || fail "Termux tmux package is missing"
grep -Fq '[[ "$CONFIG_HOME" == /* ]] || CONFIG_HOME="$HOME/.config"' utils/symlinks || fail "Installer must normalize XDG_CONFIG_HOME"
grep -Fq '# BEGIN dotfiles: Bash login shell' utils/symlinks || fail "Bash login shells must load .bashrc"
grep -Fq 'prepare_tool_config_dir "$source_dir" "$dest_dir" "$source_dir" || return 1' utils/symlinks || fail "tmux must not write through an unmanaged config symlink"
grep -Fq 'Skipping standalone Vim configuration; Vim is not installed' utils/symlinks || fail "Termux must skip the uninstalled standalone Vim config"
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
for tool in bat cargo docker environment fastfetch fd fzf git lsd neovim packages ripgrep starship termux visuals yap zoxide; do
	[[ -d "config/tools/$tool" ]] || fail "Missing central tool directory: $tool"
done

# Tool configuration must have one canonical home, not shell-specific copies
# or top-level compatibility symlinks.
[[ ! -e config/bash/git ]] || fail "Git must not be stored under config/bash"
[[ -f config/git/config ]] || fail "Canonical Git config must live in config/git/config"
grep -Fq 'path = config.local' config/git/config || fail "Git must include the untracked machine-local config"
grep -Fq 'local source_dir="$CONFIG_DIR/git"' utils/symlinks || fail "Git config linker must use config/git"
grep -Fq 'mv -- "$HOME/.gitconfig" "$dest_dir/config.local"' utils/symlinks || fail "Git linker must migrate the old home config safely"
grep -Fq 'delta --version' utils/symlinks || fail "Git linker must validate the Delta executable before enabling it"
grep -Fq 'git config --file "$dest_dir/config.local" core.pager delta' utils/symlinks || fail "Git linker must configure the verified Git Delta pager"
grep -Fq 'git-delta' utils/packages || fail "Git Delta package must be included in supported package manifests"
grep -Fq 'local source_path="$CONFIG_DIR/tools"' utils/symlinks || fail "Git shell adapters must remain under the shared tool integration tree"
[[ ! -e config/bash/git/setup ]] || fail "Obsolete Bash Git setup wrapper must be removed"
for legacy in bat fastfetch lsd; do
	[[ ! -e "config/$legacy" && ! -L "config/$legacy" ]] || fail "Duplicate config/$legacy path must be removed"
done
grep -Fq 'Each CLI tool owns exactly one directory here' config/tools/README.md || fail "Canonical tool ownership must be documented"
grep -Fq 'There are no' config/tools/README.md || fail "Legacy compatibility paths must be documented as removed"
grep -Fq 'zsh-autosuggestions' config/zsh/plugins.zsh || fail "Portable Zsh autosuggestions fallback is missing"
grep -Fq 'zsh-syntax-highlighting' config/zsh/plugins.zsh || fail "Portable Zsh syntax-highlighting fallback is missing"

pass "Platform package and dotfile manifests"

python3 - <<'PY'
import json
import tomllib
from pathlib import Path

root = Path(".")
launcher_init = (root / "config/launcher/integrations/hyprland/init.lua").read_text()
launcher_apps = json.loads((root / "config/launcher/config/apps.json").read_text())["applications"]
if 'SUPER + SHIFT + Q' not in launcher_init or 'launcherctl" sessions' not in launcher_init:
    raise SystemExit("Sessions menu keybinding is missing")
if not (root / "config/launcher/bin/sessions").is_file():
    raise SystemExit("Sessions menu script is missing")
palette = tomllib.loads((root / "config/theme/minmax-phosphor/colors.toml").read_text())
canonical = {
    "background": "#202A21",
    "black": "#090d08",
    "foreground": "#9acb78",
    "bright": "#c4e6a0",
    "mid": "#79a85b",
    "dim": "#58734a",
    "muted": "#344b32",
    "accent": "#d6a45d",
    "accent_bright": "#efc477",
    "string": "#b6bd78",
    "red": "#d97968",
    "bright_red": "#ef9888",
}
for key, value in canonical.items():
    if palette.get(key, "").lower() != value.lower():
        raise SystemExit(f"Canonical Minmax Phosphor color mismatch: {key}")
properties = {}

for line in (root / "config/termux/colors.properties").read_text().splitlines():
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    key, value = line.split("=", 1)
    properties[key.strip()] = value.strip()

mapping = {
    "background": "background",
    "foreground": "foreground",
    "cursor": "bright",
    "color0": "black",
    "color1": "red",
    "color2": "mid",
    "color3": "accent",
    "color4": "dim",
    "color5": "color5",
    "color6": "color6",
    "color7": "foreground",
    "color8": "muted",
    "color9": "bright_red",
    "color10": "bright",
    "color11": "accent_bright",
    "color12": "mid",
    "color13": "color13",
    "color14": "color14",
    "color15": "bright",
}

for termux_key, palette_key in mapping.items():
    actual = properties.get(termux_key)
    expected = palette.get(palette_key)
    if actual is None or actual.lower() != expected.lower():
        raise SystemExit(
            f"Termux palette mismatch: {termux_key}={actual!r}, "
            f"expected {expected!r} from {palette_key}"
        )

def strip_jsonc_comments(source):
    output = []
    in_string = False
    escaped = False
    index = 0

    while index < len(source):
        char = source[index]
        if in_string:
            output.append(char)
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
            index += 1
        elif char == '"':
            in_string = True
            output.append(char)
            index += 1
        elif source.startswith("//", index):
            while index < len(source) and source[index] != "\n":
                index += 1
        else:
            output.append(char)
            index += 1

    return "".join(output)

fastfetch = json.loads(
    strip_jsonc_comments((root / "config/tools/fastfetch/config/config.termux.jsonc").read_text())
)
logo = fastfetch.get("logo", {})

if logo.get("type") != "file-raw":
    raise SystemExit("Termux Fastfetch must use the raw-text logo backend")
if logo.get("source") != "~/.config/fastfetch/logo-termux.txt":
    raise SystemExit("Termux Fastfetch must use the platform-specific XDG logo path")
if not (root / "config/tools/fastfetch/config/logo-termux.txt").is_file():
    raise SystemExit("Termux Fastfetch raw logo source is missing")

# Verify the Minmax Phosphor port is installed and selected by each app.
import plistlib

bat_theme = plistlib.loads((root / "config/tools/bat/config/themes/Minmax-Phosphor.tmTheme").read_bytes())
if bat_theme.get("name") != "Minmax Phosphor":
    raise SystemExit("bat theme is not named Minmax Phosphor")
bat_base = bat_theme["settings"][0]["settings"]
if bat_base.get("foreground") != "#9acb78" or bat_base.get("background") != "#202A21":
    raise SystemExit("bat base colors do not match Minmax Phosphor")

for path in ("config/tools/bat/shared.sh", "config/tools/environment/fish.fish"):
    if 'BAT_THEME "Minmax-Phosphor"' not in (root / path).read_text() and 'BAT_THEME="Minmax-Phosphor"' not in (root / path).read_text():
        raise SystemExit(f"bat theme is not selected in {path}")

fzf_defaults = (root / "config/tools/fzf/defaults").read_text()
for color in ("#9acb78", "#c4e6a0", "#344b32", "bg:#202A21", "gutter:#202A21"):
    if color not in fzf_defaults:
        raise SystemExit(f"Canonical FZF defaults are missing {color}")
if "gutter:-1" in fzf_defaults:
    raise SystemExit("Canonical FZF gutter must use the opaque Minmax background")

for path in ("config/tools/fzf/shared.sh", "config/tools/fzf/fish.fish"):
    if "tools/fzf/defaults" not in (root / path).read_text():
        raise SystemExit(f"FZF shell adapter does not read the shared defaults file: {path}")

for path in ("config/launcher/config/fzf/theme.sh", "config/zplay/zplay"):
    source = (root / path).read_text()
    if "dotfiles/tools/fzf/defaults" not in source or "FZF_DEFAULT_OPTS" not in source:
        raise SystemExit(f"{path} must load the canonical FZF defaults")
    if "--color=" in source:
        raise SystemExit(f"{path} must not duplicate the canonical FZF color palette")

launcherctl = (root / "config/launcher/bin/launcherctl").read_text()
launcher_kitty = (root / "config/launcher/kitty.conf").read_text()
kitty_config = (root / "config/kitty/kitty.conf").read_text()
if "map ctrl+/ send_text all \\x1f" not in kitty_config:
    raise SystemExit("Kitty must forward Ctrl+/ as Ctrl-_ for the Neovim Codex toggle")
launcher_fzf = (root / "config/launcher/config/fzf/theme.sh").read_text()
zplay = (root / "config/zplay/zplay").read_text()
if "--override background_opacity=1.0" not in launcherctl or "background_opacity=0.88" in launcherctl:
    raise SystemExit("Launcher Kitty window must be fully opaque")
if "background_opacity 1.0" not in launcher_kitty or "background_opacity 1.0" not in kitty_config:
    raise SystemExit("Launcher and main Kitty configurations must use opaque backgrounds")
if "gutter:#202A21" not in fzf_defaults or "gutter:-1" in fzf_defaults:
    raise SystemExit("Shared FZF defaults must use the opaque Minmax gutter")

preview = (root / "config/zplay/preview.sh").read_text()
if "38;2;196;230;160" not in preview or "38;2;214;164;93" not in preview or "1;36m" in preview:
    raise SystemExit("zplay preview does not use Minmax Phosphor ANSI colors")

waybar = (root / "config/waybar/style.css").read_text()
if "#c4e6a0" not in waybar or "#ffffff" in waybar:
    raise SystemExit("Waybar contains colors outside the Minmax Phosphor palette")
if "background-color: #202A21;" not in waybar:
    raise SystemExit("Waybar surface does not match the Neovim background")

hypr = (root / "config/hypr/modules/appearance.lua").read_text()
if "rgba(79a85bff)" not in hypr or "rgba(c4e6a0ff)" not in hypr or "rgba(58734a99)" not in hypr:
    raise SystemExit("Hyprland borders do not use Minmax Phosphor")

nvim_theme = (root / "config/nvim/lua/core/theme.lua").read_text()
if 'apply("minmax-phosphor")' not in nvim_theme:
    raise SystemExit("Neovim does not default to Minmax Phosphor")
if '{ name = "minmax-phosphor", repo = "soulz3r/minmax.nvim", priority = 1000 }' not in nvim_theme:
    raise SystemExit("Minmax must be registered with colorscheme priority")
if 'theme.name ~= "minmax-phosphor"' not in nvim_theme:
    raise SystemExit("Minmax must load eagerly before startup theme selection")
if "CVIMOpaqueSurfaces" in nvim_theme or "opaque_surfaces" in nvim_theme:
    raise SystemExit("Neovim must not override colorscheme-owned editor surface highlights")

ui_colors = (root / "config/nvim/lua/ui/colors.lua").read_text()
if "if is_unset(group)" not in ui_colors:
    raise SystemExit("Neovim UI fallbacks must preserve highlights supplied by the active colorscheme")

# Standalone Vim must use the native Minmax port, not a different colorscheme.
vimrc = (root / "config/vim/vimrc").read_text()
vim_theme = (root / "config/vim/colors/minmax-phosphor.vim").read_text()
if "colorscheme minmax-phosphor" not in vimrc:
    raise SystemExit("Standalone Vim does not default to Minmax Phosphor")
if "hi cStatement" not in vim_theme or "hi cppType" not in vim_theme:
    raise SystemExit("Vim Minmax colorscheme is missing C/C++ syntax groups")
for color in ("#202A21", "#090d08", "#9acb78", "#c4e6a0", "#79a85b",
              "#58734a", "#344b32", "#d6a45d", "#efc477",
              "#b6bd78", "#d97968"):
    if color.lower() not in vim_theme.lower():
        raise SystemExit(f"Vim Minmax colorscheme is missing palette color {color}")

# Other terminal tools must retain the same canonical palette mapping.
kitty = (root / "config/kitty/minmax-phosphor.conf").read_text()
starship = (root / "config/tools/starship/starship.toml").read_text()
launcher_yazi = (root / "config/launcher/yazi/theme.toml").read_text()
if "background #202A21" not in kitty or "tab_bar_background      #202A21" not in kitty or "foreground #9acb78" not in kitty:
    raise SystemExit("Kitty surface does not match the Neovim Minmax background")
if "#9acb78" not in starship or "#d97968" not in starship:
    raise SystemExit("Starship does not use Minmax Phosphor")
if "#202A21" not in launcher_yazi or "#9acb78" not in launcher_yazi:
    raise SystemExit("Launcher Yazi does not use Minmax Phosphor")
if 'inactive = { fg = "#58734a", bg = "#202A21" }' not in launcher_yazi or 'overall = { fg = "#9acb78", bg = "#202A21" }' not in launcher_yazi:
    raise SystemExit("Launcher Yazi panels must use the Neovim background")
if 'fg = "#202A21"' in launcher_yazi or 'fg = "#090d08"' not in launcher_yazi:
    raise SystemExit("Launcher Yazi accent text must use Minmax black (#090d08)")
cliamp = tomllib.loads((root / "config/cliamp/config.toml").read_text())
if cliamp.get("theme") != "minmax-phosphor":
    raise SystemExit("CLIamp does not select Minmax Phosphor")

print("PASS Minmax Phosphor application themes")
print("PASS Termux palette matches canonical Minmax Phosphor TOML")
print("PASS Termux Fastfetch JSONC and Chafa logo configuration")
PY

pass "Theme and Termux Fastfetch consistency"



python3 - <<'PY'
import tomllib
from pathlib import Path

root = Path(".")
config = tomllib.loads((root / "config/codex/config.toml").read_text())
if config.get("approval_policy") != "on-request":
    raise SystemExit("Codex must retain interactive approval")
if config.get("sandbox_mode") != "workspace-write":
    raise SystemExit("Codex must use workspace-write sandboxing")
if config.get("shell_environment_policy", {}).get("ignore_default_excludes") is not False:
    raise SystemExit("Codex environment secret filtering must remain enabled")

for skill in ("c-development", "terminal-tools", "dotfiles"):
    source = (root / "config/codex/skills" / skill / "SKILL.md").read_text()
    if not source.startswith("---\n") or "\nname: " not in source or "\ndescription: " not in source:
        raise SystemExit(f"Codex skill metadata is incomplete: {skill}")

rules = (root / "config/codex/rules/default.rules").read_text()
if "prefix_rule(" not in rules or 'decision = "prompt"' not in rules:
    raise SystemExit("Codex destructive-command rules are missing")

print("PASS Codex TOML, skills, and command rules")
PY

bash tests/codex-linking.sh || fail "Codex linking and state-preservation tests"
pass "Codex config and linking"

grep -Fq 'pkg install -U -n -y "$package"' utils/installs || fail "FreeBSD dependency checks must not refresh the repository for every package"
grep -Fq 'pkg install -U -y "${safe_packages[@]}"' utils/installs || fail "FreeBSD batch install must reuse the refreshed repository catalogue"
grep -Fq 'llvm19 cmake gmake ninja pkgconf tree-sitter-cli' utils/packages || fail "FreeBSD package list must not request the unrelated fmt development library"
grep -Fq 'zsh-completions zsh-syntax-highlighting bash-completion zoxide starship shfmt' utils/packages || fail "FreeBSD package list must include shfmt for shell formatting"

grep -Fq 'vim kitty tmux xclip fastfetch fzf ripgrep fd bat yazi lazygit' utils/packages || fail "FreeBSD package list must include the native Kitty package"
grep -Fq 'include kitty-${KITTY_OS}.conf' config/kitty/kitty.conf || fail "Kitty must select an OS-specific configuration fragment"
grep -Fq 'custom_shaders phosphor-motion' config/kitty/kitty-linux.conf || fail "Linux Kitty config must retain the phosphor shader"
if grep -Fq 'custom_shaders' config/kitty/kitty-bsd.conf; then fail "FreeBSD Kitty config must not require the optional custom shader build"; fi
# Duplicate installer assertion is covered by the check near the top of this file.
bash tests/bash-linking.sh || fail "Bash XDG linking and startup"
grep -Fq 'for module in "$DOTFILES_TOOLS_DIR"/*/zsh.zsh(N)' config/zsh/.zshrc || fail "Zsh must load Zsh tool adapters"
grep -Fq '/*/fish*.fish' config/fish/conf.d/tools.fish || fail "Fish must load tool-owned Fish adapters"
[[ $(grep -Fc 'link_zsh || return 1' utils/symlinks) -eq 3 ]] || fail "Zsh must be linked on FreeBSD, Arch, and Termux"
grep -Fq 'freebsd) system_target="/usr/local/etc/zshenv"' utils/symlinks || fail "FreeBSD Zsh system startup path is missing"
grep -Fq 'arch) system_target="/etc/zshenv"' utils/symlinks || fail "Arch Zsh system startup path is missing"
grep -Fq 'termux) system_target="${PREFIX:-/data/data/com.termux/files/usr}/etc/zshenv"' utils/symlinks || fail "Termux Zsh system startup path is missing"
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
[[ $(grep -Fc 'link_tmux || return 1' utils/symlinks) -eq 3 ]] || fail "tmux must be linked on FreeBSD, Arch, and Termux"
grep -Fq '[ -n "$PREFIX" ] && [ -x "$PREFIX/bin/zsh" ]' config/tmux/tmux.conf || fail "tmux must select Termux's Zsh path"
grep -Fq 'XDG_CONFIG_HOME:-$HOME/.config}/tmux/copy.sh' config/tmux/tmux.conf || fail "tmux clipboard helper must use XDG_CONFIG_HOME"
grep -A 8 '^TERMUX_PACKAGES=' utils/packages | grep -Fq 'tmux' || fail "Termux tmux package is missing"
grep -Fq '[[ "$CONFIG_HOME" == /* ]] || CONFIG_HOME="$HOME/.config"' utils/symlinks || fail "Installer must normalize XDG_CONFIG_HOME"
grep -Fq '# BEGIN dotfiles: Bash login shell' utils/symlinks || fail "Bash login shells must load .bashrc"
grep -Fq 'prepare_tool_config_dir "$source_dir" "$dest_dir" "$source_dir" || return 1' utils/symlinks || fail "tmux must not write through an unmanaged config symlink"
grep -Fq 'Skipping standalone Vim configuration; Vim is not installed' utils/symlinks || fail "Termux must skip the uninstalled standalone Vim config"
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
for tool in bat cargo docker environment fastfetch fd fzf git lsd neovim packages ripgrep starship termux visuals yap zoxide; do
	[[ -d "config/tools/$tool" ]] || fail "Missing central tool directory: $tool"
done

# Tool configuration must have one canonical home, not shell-specific copies
# or top-level compatibility symlinks.
[[ ! -e config/bash/git ]] || fail "Git must not be stored under config/bash"
[[ -f config/git/config ]] || fail "Canonical Git config must live in config/git/config"
grep -Fq 'path = config.local' config/git/config || fail "Git must include the untracked machine-local config"
grep -Fq 'local source_dir="$CONFIG_DIR/git"' utils/symlinks || fail "Git config linker must use config/git"
grep -Fq 'mv -- "$HOME/.gitconfig" "$dest_dir/config.local"' utils/symlinks || fail "Git linker must migrate the old home config safely"
grep -Fq 'delta --version' utils/symlinks || fail "Git linker must validate the Delta executable before enabling it"
grep -Fq 'git config --file "$dest_dir/config.local" core.pager delta' utils/symlinks || fail "Git linker must configure the verified Git Delta pager"
grep -Fq 'git-delta' utils/packages || fail "Git Delta package must be included in supported package manifests"
grep -Fq 'local source_path="$CONFIG_DIR/tools"' utils/symlinks || fail "Git shell adapters must remain under the shared tool integration tree"
[[ ! -e config/bash/git/setup ]] || fail "Obsolete Bash Git setup wrapper must be removed"
for legacy in bat fastfetch lsd; do
	[[ ! -e "config/$legacy" && ! -L "config/$legacy" ]] || fail "Duplicate config/$legacy path must be removed"
done
grep -Fq 'Each CLI tool owns exactly one directory here' config/tools/README.md || fail "Canonical tool ownership must be documented"
grep -Fq 'There are no' config/tools/README.md || fail "Legacy compatibility paths must be documented as removed"
grep -Fq 'zsh-autosuggestions' config/zsh/plugins.zsh || fail "Portable Zsh autosuggestions fallback is missing"
grep -Fq 'zsh-syntax-highlighting' config/zsh/plugins.zsh || fail "Portable Zsh syntax-highlighting fallback is missing"

pass "Platform package and dotfile manifests"

python3 - <<'PY'
import json
import tomllib
from pathlib import Path

root = Path(".")
launcher_init = (root / "config/launcher/integrations/hyprland/init.lua").read_text()
launcher_apps = json.loads((root / "config/launcher/config/apps.json").read_text())["applications"]
if 'SUPER + SHIFT + Q' not in launcher_init or 'launcherctl" sessions' not in launcher_init:
    raise SystemExit("Sessions menu keybinding is missing")
if not (root / "config/launcher/bin/sessions").is_file():
    raise SystemExit("Sessions menu script is missing")
palette = tomllib.loads((root / "config/theme/minmax-phosphor/colors.toml").read_text())
canonical = {
    "background": "#202A21",
    "black": "#090d08",
    "foreground": "#9acb78",
    "bright": "#c4e6a0",
    "mid": "#79a85b",
    "dim": "#58734a",
    "muted": "#344b32",
    "accent": "#d6a45d",
    "accent_bright": "#efc477",
    "string": "#b6bd78",
    "red": "#d97968",
    "bright_red": "#ef9888",
}
for key, value in canonical.items():
    if palette.get(key, "").lower() != value.lower():
        raise SystemExit(f"Canonical Minmax Phosphor color mismatch: {key}")
properties = {}

for line in (root / "config/termux/colors.properties").read_text().splitlines():
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    key, value = line.split("=", 1)
    properties[key.strip()] = value.strip()

mapping = {
    "background": "background",
    "foreground": "foreground",
    "cursor": "bright",
    "color0": "black",
    "color1": "red",
    "color2": "mid",
    "color3": "accent",
    "color4": "dim",
    "color5": "color5",
    "color6": "color6",
    "color7": "foreground",
    "color8": "muted",
    "color9": "bright_red",
    "color10": "bright",
    "color11": "accent_bright",
    "color12": "mid",
    "color13": "color13",
    "color14": "color14",
    "color15": "bright",
}

for termux_key, palette_key in mapping.items():
    actual = properties.get(termux_key)
    expected = palette.get(palette_key)
    if actual is None or actual.lower() != expected.lower():
        raise SystemExit(
            f"Termux palette mismatch: {termux_key}={actual!r}, "
            f"expected {expected!r} from {palette_key}"
        )

def strip_jsonc_comments(source):
    output = []
    in_string = False
    escaped = False
    index = 0

    while index < len(source):
        char = source[index]
        if in_string:
            output.append(char)
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
            index += 1
        elif char == '"':
            in_string = True
            output.append(char)
            index += 1
        elif source.startswith("//", index):
            while index < len(source) and source[index] != "\n":
                index += 1
        else:
            output.append(char)
            index += 1

    return "".join(output)

fastfetch = json.loads(
    strip_jsonc_comments((root / "config/tools/fastfetch/config/config.termux.jsonc").read_text())
)
logo = fastfetch.get("logo", {})

if logo.get("type") != "file-raw":
    raise SystemExit("Termux Fastfetch must use the raw-text logo backend")
if logo.get("source") != "~/.config/fastfetch/logo-termux.txt":
    raise SystemExit("Termux Fastfetch must use the platform-specific XDG logo path")
if not (root / "config/tools/fastfetch/config/logo-termux.txt").is_file():
    raise SystemExit("Termux Fastfetch raw logo source is missing")

# Verify the Minmax Phosphor port is installed and selected by each app.
import plistlib

bat_theme = plistlib.loads((root / "config/tools/bat/config/themes/Minmax-Phosphor.tmTheme").read_bytes())
if bat_theme.get("name") != "Minmax Phosphor":
    raise SystemExit("bat theme is not named Minmax Phosphor")
bat_base = bat_theme["settings"][0]["settings"]
if bat_base.get("foreground") != "#9acb78" or bat_base.get("background") != "#202A21":
    raise SystemExit("bat base colors do not match Minmax Phosphor")

for path in ("config/tools/bat/shared.sh", "config/tools/environment/fish.fish"):
    if 'BAT_THEME "Minmax-Phosphor"' not in (root / path).read_text() and 'BAT_THEME="Minmax-Phosphor"' not in (root / path).read_text():
        raise SystemExit(f"bat theme is not selected in {path}")

fzf_defaults = (root / "config/tools/fzf/defaults").read_text()
for color in ("#9acb78", "#c4e6a0", "#344b32", "bg:#202A21", "gutter:#202A21"):
    if color not in fzf_defaults:
        raise SystemExit(f"Canonical FZF defaults are missing {color}")
if "gutter:-1" in fzf_defaults:
    raise SystemExit("Canonical FZF gutter must use the opaque Minmax background")

for path in ("config/tools/fzf/shared.sh", "config/tools/fzf/fish.fish"):
    if "tools/fzf/defaults" not in (root / path).read_text():
        raise SystemExit(f"FZF shell adapter does not read the shared defaults file: {path}")

for path in ("config/launcher/config/fzf/theme.sh", "config/zplay/zplay"):
    source = (root / path).read_text()
    if "dotfiles/tools/fzf/defaults" not in source or "FZF_DEFAULT_OPTS" not in source:
        raise SystemExit(f"{path} must load the canonical FZF defaults")
    if "--color=" in source:
        raise SystemExit(f"{path} must not duplicate the canonical FZF color palette")

launcherctl = (root / "config/launcher/bin/launcherctl").read_text()
launcher_kitty = (root / "config/launcher/kitty.conf").read_text()
kitty_config = (root / "config/kitty/kitty.conf").read_text()
if "map ctrl+/ send_text all \\x1f" not in kitty_config:
    raise SystemExit("Kitty must forward Ctrl+/ as Ctrl-_ for the Neovim Codex toggle")
launcher_fzf = (root / "config/launcher/config/fzf/theme.sh").read_text()
zplay = (root / "config/zplay/zplay").read_text()
if "--override background_opacity=1.0" not in launcherctl or "background_opacity=0.88" in launcherctl:
    raise SystemExit("Launcher Kitty window must be fully opaque")
if "background_opacity 1.0" not in launcher_kitty or "background_opacity 1.0" not in kitty_config:
    raise SystemExit("Launcher and main Kitty configurations must use opaque backgrounds")
if "gutter:#202A21" not in fzf_defaults or "gutter:-1" in fzf_defaults:
    raise SystemExit("Shared FZF defaults must use the opaque Minmax gutter")

preview = (root / "config/zplay/preview.sh").read_text()
if "38;2;196;230;160" not in preview or "38;2;214;164;93" not in preview or "1;36m" in preview:
    raise SystemExit("zplay preview does not use Minmax Phosphor ANSI colors")

waybar = (root / "config/waybar/style.css").read_text()
if "#c4e6a0" not in waybar or "#ffffff" in waybar:
    raise SystemExit("Waybar contains colors outside the Minmax Phosphor palette")
if "background-color: #202A21;" not in waybar:
    raise SystemExit("Waybar surface does not match the Neovim background")

hypr = (root / "config/hypr/modules/appearance.lua").read_text()
if "rgba(79a85bff)" not in hypr or "rgba(c4e6a0ff)" not in hypr or "rgba(58734a99)" not in hypr:
    raise SystemExit("Hyprland borders do not use Minmax Phosphor")

nvim_theme = (root / "config/nvim/lua/core/theme.lua").read_text()
if 'apply("minmax-phosphor")' not in nvim_theme:
    raise SystemExit("Neovim does not default to Minmax Phosphor")
if '{ name = "minmax-phosphor", repo = "soulz3r/minmax.nvim", priority = 1000 }' not in nvim_theme:
    raise SystemExit("Minmax must be registered with colorscheme priority")
if 'theme.name ~= "minmax-phosphor"' not in nvim_theme:
    raise SystemExit("Minmax must load eagerly before startup theme selection")
if "CVIMOpaqueSurfaces" in nvim_theme or "opaque_surfaces" in nvim_theme:
    raise SystemExit("Neovim must not override colorscheme-owned editor surface highlights")

ui_colors = (root / "config/nvim/lua/ui/colors.lua").read_text()
if "if is_unset(group)" not in ui_colors:
    raise SystemExit("Neovim UI fallbacks must preserve highlights supplied by the active colorscheme")

# Standalone Vim must use the native Minmax port, not a different colorscheme.
vimrc = (root / "config/vim/vimrc").read_text()
vim_theme = (root / "config/vim/colors/minmax-phosphor.vim").read_text()
if "colorscheme minmax-phosphor" not in vimrc:
    raise SystemExit("Standalone Vim does not default to Minmax Phosphor")
if "hi cStatement" not in vim_theme or "hi cppType" not in vim_theme:
    raise SystemExit("Vim Minmax colorscheme is missing C/C++ syntax groups")
for color in ("#202A21", "#090d08", "#9acb78", "#c4e6a0", "#79a85b",
              "#58734a", "#344b32", "#d6a45d", "#efc477",
              "#b6bd78", "#d97968"):
    if color.lower() not in vim_theme.lower():
        raise SystemExit(f"Vim Minmax colorscheme is missing palette color {color}")

# Other terminal tools must retain the same canonical palette mapping.
kitty = (root / "config/kitty/minmax-phosphor.conf").read_text()
starship = (root / "config/tools/starship/starship.toml").read_text()
launcher_yazi = (root / "config/launcher/yazi/theme.toml").read_text()
if "background #202A21" not in kitty or "tab_bar_background      #202A21" not in kitty or "foreground #9acb78" not in kitty:
    raise SystemExit("Kitty surface does not match the Neovim Minmax background")
if "#9acb78" not in starship or "#d97968" not in starship:
    raise SystemExit("Starship does not use Minmax Phosphor")
if "#202A21" not in launcher_yazi or "#9acb78" not in launcher_yazi:
    raise SystemExit("Launcher Yazi does not use Minmax Phosphor")
if 'inactive = { fg = "#58734a", bg = "#202A21" }' not in launcher_yazi or 'overall = { fg = "#9acb78", bg = "#202A21" }' not in launcher_yazi:
    raise SystemExit("Launcher Yazi panels must use the Neovim background")
if 'fg = "#202A21"' in launcher_yazi or 'fg = "#090d08"' not in launcher_yazi:
    raise SystemExit("Launcher Yazi accent text must use Minmax black (#090d08)")
cliamp = tomllib.loads((root / "config/cliamp/config.toml").read_text())
if cliamp.get("theme") != "minmax-phosphor":
    raise SystemExit("CLIamp does not select Minmax Phosphor")

print("PASS Minmax Phosphor application themes")
print("PASS Termux palette matches canonical Minmax Phosphor TOML")
print("PASS Termux Fastfetch JSONC and Chafa logo configuration")
PY

pass "Theme and Termux Fastfetch consistency"



python3 - <<'PY'
import tomllib
from pathlib import Path

root = Path(".")
config = tomllib.loads((root / "config/codex/config.toml").read_text())
if config.get("approval_policy") != "on-request":
    raise SystemExit("Codex must retain interactive approval")
if config.get("sandbox_mode") != "workspace-write":
    raise SystemExit("Codex must use workspace-write sandboxing")
if config.get("shell_environment_policy", {}).get("ignore_default_excludes") is not False:
    raise SystemExit("Codex environment secret filtering must remain enabled")

for skill in ("c-development", "terminal-tools", "dotfiles"):
    source = (root / "config/codex/skills" / skill / "SKILL.md").read_text()
    if not source.startswith("---\n") or "\nname: " not in source or "\ndescription: " not in source:
        raise SystemExit(f"Codex skill metadata is incomplete: {skill}")

rules = (root / "config/codex/rules/default.rules").read_text()
if "prefix_rule(" not in rules or 'decision = "prompt"' not in rules:
    raise SystemExit("Codex destructive-command rules are missing")

print("PASS Codex TOML, skills, and command rules")
PY

bash tests/codex-linking.sh || fail "Codex linking and state-preservation tests"
pass "Codex config and linking"

grep -Fq 'pkg install -U -n -y "$package"' utils/installs || fail "FreeBSD dependency checks must not refresh the repository for every package"
grep -Fq 'pkg install -U -y "${safe_packages[@]}"' utils/installs || fail "FreeBSD batch install must reuse the refreshed repository catalogue"
grep -Fq 'llvm19 cmake gmake ninja pkgconf tree-sitter-cli' utils/packages || fail "FreeBSD package list must not request the unrelated fmt development library"
grep -Fq 'zsh-completions zsh-syntax-highlighting bash-completion zoxide starship shfmt' utils/packages || fail "FreeBSD package list must include shfmt for shell formatting"

grep -Fq 'vim kitty tmux xclip fastfetch fzf ripgrep fd bat yazi lazygit' utils/packages || fail "FreeBSD package list must include the native Kitty package"
grep -Fq 'include kitty-${KITTY_OS}.conf' config/kitty/kitty.conf || fail "Kitty must select an OS-specific configuration fragment"
grep -Fq 'custom_shaders phosphor-motion' config/kitty/kitty-linux.conf || fail "Linux Kitty config must retain the phosphor shader"
if grep -Fq 'custom_shaders' config/kitty/kitty-bsd.conf; then fail "FreeBSD Kitty config must not require the optional custom shader build"; fi
# Duplicate installer/shell checks are covered by the canonical assertions near the top of this file.
grep -Fq '/*/fish*.fish' config/fish/conf.d/tools.fish || fail "Fish must load tool-owned Fish adapters"
[[ $(grep -Fc 'link_zsh || return 1' utils/symlinks) -eq 3 ]] || fail "Zsh must be linked on FreeBSD, Arch, and Termux"
grep -Fq 'freebsd) system_target="/usr/local/etc/zshenv"' utils/symlinks || fail "FreeBSD Zsh system startup path is missing"
grep -Fq 'arch) system_target="/etc/zshenv"' utils/symlinks || fail "Arch Zsh system startup path is missing"
grep -Fq 'termux) system_target="${PREFIX:-/data/data/com.termux/files/usr}/etc/zshenv"' utils/symlinks || fail "Termux Zsh system startup path is missing"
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
[[ $(grep -Fc 'link_tmux || return 1' utils/symlinks) -eq 3 ]] || fail "tmux must be linked on FreeBSD, Arch, and Termux"
grep -Fq '[ -n "$PREFIX" ] && [ -x "$PREFIX/bin/zsh" ]' config/tmux/tmux.conf || fail "tmux must select Termux's Zsh path"
grep -Fq 'XDG_CONFIG_HOME:-$HOME/.config}/tmux/copy.sh' config/tmux/tmux.conf || fail "tmux clipboard helper must use XDG_CONFIG_HOME"
grep -A 8 '^TERMUX_PACKAGES=' utils/packages | grep -Fq 'tmux' || fail "Termux tmux package is missing"
grep -Fq '[[ "$CONFIG_HOME" == /* ]] || CONFIG_HOME="$HOME/.config"' utils/symlinks || fail "Installer must normalize XDG_CONFIG_HOME"
grep -Fq '# BEGIN dotfiles: Bash login shell' utils/symlinks || fail "Bash login shells must load .bashrc"
grep -Fq 'prepare_tool_config_dir "$source_dir" "$dest_dir" "$source_dir" || return 1' utils/symlinks || fail "tmux must not write through an unmanaged config symlink"
grep -Fq 'Skipping standalone Vim configuration; Vim is not installed' utils/symlinks || fail "Termux must skip the uninstalled standalone Vim config"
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
for tool in bat cargo docker environment fastfetch fd fzf git lsd neovim packages ripgrep starship termux visuals yap zoxide; do
	[[ -d "config/tools/$tool" ]] || fail "Missing central tool directory: $tool"
done

# Tool configuration must have one canonical home, not shell-specific copies
# or top-level compatibility symlinks.
[[ ! -e config/bash/git ]] || fail "Git must not be stored under config/bash"
[[ -f config/git/config ]] || fail "Canonical Git config must live in config/git/config"
grep -Fq 'path = config.local' config/git/config || fail "Git must include the untracked machine-local config"
grep -Fq 'local source_dir="$CONFIG_DIR/git"' utils/symlinks || fail "Git config linker must use config/git"
grep -Fq 'mv -- "$HOME/.gitconfig" "$dest_dir/config.local"' utils/symlinks || fail "Git linker must migrate the old home config safely"
grep -Fq 'delta --version' utils/symlinks || fail "Git linker must validate the Delta executable before enabling it"
grep -Fq 'git config --file "$dest_dir/config.local" core.pager delta' utils/symlinks || fail "Git linker must configure the verified Git Delta pager"
grep -Fq 'git-delta' utils/packages || fail "Git Delta package must be included in supported package manifests"
grep -Fq 'local source_path="$CONFIG_DIR/tools"' utils/symlinks || fail "Git shell adapters must remain under the shared tool integration tree"
[[ ! -e config/bash/git/setup ]] || fail "Obsolete Bash Git setup wrapper must be removed"
for legacy in bat fastfetch lsd; do
	[[ ! -e "config/$legacy" && ! -L "config/$legacy" ]] || fail "Duplicate config/$legacy path must be removed"
done
grep -Fq 'Each CLI tool owns exactly one directory here' config/tools/README.md || fail "Canonical tool ownership must be documented"
grep -Fq 'There are no' config/tools/README.md || fail "Legacy compatibility paths must be documented as removed"
grep -Fq 'zsh-autosuggestions' config/zsh/plugins.zsh || fail "Portable Zsh autosuggestions fallback is missing"
grep -Fq 'zsh-syntax-highlighting' config/zsh/plugins.zsh || fail "Portable Zsh syntax-highlighting fallback is missing"

pass "Platform package and dotfile manifests"

python3 - <<'PY'
import json
import tomllib
from pathlib import Path

root = Path(".")
launcher_init = (root / "config/launcher/integrations/hyprland/init.lua").read_text()
launcher_apps = json.loads((root / "config/launcher/config/apps.json").read_text())["applications"]
if 'SUPER + SHIFT + Q' not in launcher_init or 'launcherctl" sessions' not in launcher_init:
    raise SystemExit("Sessions menu keybinding is missing")
if not (root / "config/launcher/bin/sessions").is_file():
    raise SystemExit("Sessions menu script is missing")
palette = tomllib.loads((root / "config/theme/minmax-phosphor/colors.toml").read_text())
canonical = {
    "background": "#202A21",
    "black": "#090d08",
    "foreground": "#9acb78",
    "bright": "#c4e6a0",
    "mid": "#79a85b",
    "dim": "#58734a",
    "muted": "#344b32",
    "accent": "#d6a45d",
    "accent_bright": "#efc477",
    "string": "#b6bd78",
    "red": "#d97968",
    "bright_red": "#ef9888",
}
for key, value in canonical.items():
    if palette.get(key, "").lower() != value.lower():
        raise SystemExit(f"Canonical Minmax Phosphor color mismatch: {key}")
properties = {}

for line in (root / "config/termux/colors.properties").read_text().splitlines():
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    key, value = line.split("=", 1)
    properties[key.strip()] = value.strip()

mapping = {
    "background": "background",
    "foreground": "foreground",
    "cursor": "bright",
    "color0": "black",
    "color1": "red",
    "color2": "mid",
    "color3": "accent",
    "color4": "dim",
    "color5": "color5",
    "color6": "color6",
    "color7": "foreground",
    "color8": "muted",
    "color9": "bright_red",
    "color10": "bright",
    "color11": "accent_bright",
    "color12": "mid",
    "color13": "color13",
    "color14": "color14",
    "color15": "bright",
}

for termux_key, palette_key in mapping.items():
    actual = properties.get(termux_key)
    expected = palette.get(palette_key)
    if actual is None or actual.lower() != expected.lower():
        raise SystemExit(
            f"Termux palette mismatch: {termux_key}={actual!r}, "
            f"expected {expected!r} from {palette_key}"
        )

def strip_jsonc_comments(source):
    output = []
    in_string = False
    escaped = False
    index = 0

    while index < len(source):
        char = source[index]
        if in_string:
            output.append(char)
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
            index += 1
        elif char == '"':
            in_string = True
            output.append(char)
            index += 1
        elif source.startswith("//", index):
            while index < len(source) and source[index] != "\n":
                index += 1
        else:
            output.append(char)
            index += 1

    return "".join(output)

fastfetch = json.loads(
    strip_jsonc_comments((root / "config/tools/fastfetch/config/config.termux.jsonc").read_text())
)
logo = fastfetch.get("logo", {})

if logo.get("type") != "file-raw":
    raise SystemExit("Termux Fastfetch must use the raw-text logo backend")
if logo.get("source") != "~/.config/fastfetch/logo-termux.txt":
    raise SystemExit("Termux Fastfetch must use the platform-specific XDG logo path")
if not (root / "config/tools/fastfetch/config/logo-termux.txt").is_file():
    raise SystemExit("Termux Fastfetch raw logo source is missing")

# Verify the Minmax Phosphor port is installed and selected by each app.
import plistlib

bat_theme = plistlib.loads((root / "config/tools/bat/config/themes/Minmax-Phosphor.tmTheme").read_bytes())
if bat_theme.get("name") != "Minmax Phosphor":
    raise SystemExit("bat theme is not named Minmax Phosphor")
bat_base = bat_theme["settings"][0]["settings"]
if bat_base.get("foreground") != "#9acb78" or bat_base.get("background") != "#202A21":
    raise SystemExit("bat base colors do not match Minmax Phosphor")

for path in ("config/tools/bat/shared.sh", "config/tools/environment/fish.fish"):
    if 'BAT_THEME "Minmax-Phosphor"' not in (root / path).read_text() and 'BAT_THEME="Minmax-Phosphor"' not in (root / path).read_text():
        raise SystemExit(f"bat theme is not selected in {path}")

fzf_defaults = (root / "config/tools/fzf/defaults").read_text()
for color in ("#9acb78", "#c4e6a0", "#344b32", "bg:#202A21", "gutter:#202A21"):
    if color not in fzf_defaults:
        raise SystemExit(f"Canonical FZF defaults are missing {color}")
if "gutter:-1" in fzf_defaults:
    raise SystemExit("Canonical FZF gutter must use the opaque Minmax background")

for path in ("config/tools/fzf/shared.sh", "config/tools/fzf/fish.fish"):
    if "tools/fzf/defaults" not in (root / path).read_text():
        raise SystemExit(f"FZF shell adapter does not read the shared defaults file: {path}")

for path in ("config/launcher/config/fzf/theme.sh", "config/zplay/zplay"):
    source = (root / path).read_text()
    if "dotfiles/tools/fzf/defaults" not in source or "FZF_DEFAULT_OPTS" not in source:
        raise SystemExit(f"{path} must load the canonical FZF defaults")
    if "--color=" in source:
        raise SystemExit(f"{path} must not duplicate the canonical FZF color palette")

launcherctl = (root / "config/launcher/bin/launcherctl").read_text()
launcher_kitty = (root / "config/launcher/kitty.conf").read_text()
kitty_config = (root / "config/kitty/kitty.conf").read_text()
if "map ctrl+/ send_text all \\x1f" not in kitty_config:
    raise SystemExit("Kitty must forward Ctrl+/ as Ctrl-_ for the Neovim Codex toggle")
launcher_fzf = (root / "config/launcher/config/fzf/theme.sh").read_text()
zplay = (root / "config/zplay/zplay").read_text()
if "--override background_opacity=1.0" not in launcherctl or "background_opacity=0.88" in launcherctl:
    raise SystemExit("Launcher Kitty window must be fully opaque")
if "background_opacity 1.0" not in launcher_kitty or "background_opacity 1.0" not in kitty_config:
    raise SystemExit("Launcher and main Kitty configurations must use opaque backgrounds")
if "gutter:#202A21" not in fzf_defaults or "gutter:-1" in fzf_defaults:
    raise SystemExit("Shared FZF defaults must use the opaque Minmax gutter")

preview = (root / "config/zplay/preview.sh").read_text()
if "38;2;196;230;160" not in preview or "38;2;214;164;93" not in preview or "1;36m" in preview:
    raise SystemExit("zplay preview does not use Minmax Phosphor ANSI colors")

waybar = (root / "config/waybar/style.css").read_text()
if "#c4e6a0" not in waybar or "#ffffff" in waybar:
    raise SystemExit("Waybar contains colors outside the Minmax Phosphor palette")
if "background-color: #202A21;" not in waybar:
    raise SystemExit("Waybar surface does not match the Neovim background")

hypr = (root / "config/hypr/modules/appearance.lua").read_text()
if "rgba(79a85bff)" not in hypr or "rgba(c4e6a0ff)" not in hypr or "rgba(58734a99)" not in hypr:
    raise SystemExit("Hyprland borders do not use Minmax Phosphor")

nvim_theme = (root / "config/nvim/lua/core/theme.lua").read_text()
if 'apply("minmax-phosphor")' not in nvim_theme:
    raise SystemExit("Neovim does not default to Minmax Phosphor")
if '{ name = "minmax-phosphor", repo = "soulz3r/minmax.nvim", priority = 1000 }' not in nvim_theme:
    raise SystemExit("Minmax must be registered with colorscheme priority")
if 'theme.name ~= "minmax-phosphor"' not in nvim_theme:
    raise SystemExit("Minmax must load eagerly before startup theme selection")
if "CVIMOpaqueSurfaces" in nvim_theme or "opaque_surfaces" in nvim_theme:
    raise SystemExit("Neovim must not override colorscheme-owned editor surface highlights")

ui_colors = (root / "config/nvim/lua/ui/colors.lua").read_text()
if "if is_unset(group)" not in ui_colors:
    raise SystemExit("Neovim UI fallbacks must preserve highlights supplied by the active colorscheme")

# Standalone Vim must use the native Minmax port, not a different colorscheme.
vimrc = (root / "config/vim/vimrc").read_text()
vim_theme = (root / "config/vim/colors/minmax-phosphor.vim").read_text()
if "colorscheme minmax-phosphor" not in vimrc:
    raise SystemExit("Standalone Vim does not default to Minmax Phosphor")
if "hi cStatement" not in vim_theme or "hi cppType" not in vim_theme:
    raise SystemExit("Vim Minmax colorscheme is missing C/C++ syntax groups")
for color in ("#202A21", "#090d08", "#9acb78", "#c4e6a0", "#79a85b",
              "#58734a", "#344b32", "#d6a45d", "#efc477",
              "#b6bd78", "#d97968"):
    if color.lower() not in vim_theme.lower():
        raise SystemExit(f"Vim Minmax colorscheme is missing palette color {color}")

# Other terminal tools must retain the same canonical palette mapping.
kitty = (root / "config/kitty/minmax-phosphor.conf").read_text()
starship = (root / "config/tools/starship/starship.toml").read_text()
launcher_yazi = (root / "config/launcher/yazi/theme.toml").read_text()
if "background #202A21" not in kitty or "tab_bar_background      #202A21" not in kitty or "foreground #9acb78" not in kitty:
    raise SystemExit("Kitty surface does not match the Neovim Minmax background")
if "#9acb78" not in starship or "#d97968" not in starship:
    raise SystemExit("Starship does not use Minmax Phosphor")
if "#202A21" not in launcher_yazi or "#9acb78" not in launcher_yazi:
    raise SystemExit("Launcher Yazi does not use Minmax Phosphor")
if 'inactive = { fg = "#58734a", bg = "#202A21" }' not in launcher_yazi or 'overall = { fg = "#9acb78", bg = "#202A21" }' not in launcher_yazi:
    raise SystemExit("Launcher Yazi panels must use the Neovim background")
if 'fg = "#202A21"' in launcher_yazi or 'fg = "#090d08"' not in launcher_yazi:
    raise SystemExit("Launcher Yazi accent text must use Minmax black (#090d08)")
cliamp = tomllib.loads((root / "config/cliamp/config.toml").read_text())
if cliamp.get("theme") != "minmax-phosphor":
    raise SystemExit("CLIamp does not select Minmax Phosphor")

print("PASS Minmax Phosphor application themes")
print("PASS Termux palette matches canonical Minmax Phosphor TOML")
print("PASS Termux Fastfetch JSONC and Chafa logo configuration")
PY

pass "Theme and Termux Fastfetch consistency"



python3 - <<'PY'
import tomllib
from pathlib import Path

root = Path(".")
config = tomllib.loads((root / "config/codex/config.toml").read_text())
if config.get("approval_policy") != "on-request":
    raise SystemExit("Codex must retain interactive approval")
if config.get("sandbox_mode") != "workspace-write":
    raise SystemExit("Codex must use workspace-write sandboxing")
if config.get("shell_environment_policy", {}).get("ignore_default_excludes") is not False:
    raise SystemExit("Codex environment secret filtering must remain enabled")

for skill in ("c-development", "terminal-tools", "dotfiles"):
    source = (root / "config/codex/skills" / skill / "SKILL.md").read_text()
    if not source.startswith("---\n") or "\nname: " not in source or "\ndescription: " not in source:
        raise SystemExit(f"Codex skill metadata is incomplete: {skill}")

rules = (root / "config/codex/rules/default.rules").read_text()
if "prefix_rule(" not in rules or 'decision = "prompt"' not in rules:
    raise SystemExit("Codex destructive-command rules are missing")

print("PASS Codex TOML, skills, and command rules")
PY

bash tests/codex-linking.sh || fail "Codex linking and state-preservation tests"
pass "Codex config and linking"

grep -Fq 'pkg install -U -n -y "$package"' utils/installs || fail "FreeBSD dependency checks must not refresh the repository for every package"
grep -Fq 'pkg install -U -y "${safe_packages[@]}"' utils/installs || fail "FreeBSD batch install must reuse the refreshed repository catalogue"
grep -Fq 'llvm19 cmake gmake ninja pkgconf tree-sitter-cli' utils/packages || fail "FreeBSD package list must not request the unrelated fmt development library"
grep -Fq 'zsh-completions zsh-syntax-highlighting bash-completion zoxide starship shfmt' utils/packages || fail "FreeBSD package list must include shfmt for shell formatting"

grep -Fq 'vim kitty tmux xclip fastfetch fzf ripgrep fd bat yazi lazygit' utils/packages || fail "FreeBSD package list must include the native Kitty package"
grep -Fq 'include kitty-${KITTY_OS}.conf' config/kitty/kitty.conf || fail "Kitty must select an OS-specific configuration fragment"
grep -Fq 'custom_shaders phosphor-motion' config/kitty/kitty-linux.conf || fail "Linux Kitty config must retain the phosphor shader"
if grep -Fq 'custom_shaders' config/kitty/kitty-bsd.conf; then fail "FreeBSD Kitty config must not require the optional custom shader build"; fi
# Duplicate installer assertion is covered by the check near the top of this file.
bash tests/bash-linking.sh || fail "Bash XDG linking and startup"
grep -Fq 'for module in "$DOTFILES_TOOLS_DIR"/*/zsh.zsh(N)' config/zsh/.zshrc || fail "Zsh must load Zsh tool adapters"
grep -Fq '/*/fish*.fish' config/fish/conf.d/tools.fish || fail "Fish must load tool-owned Fish adapters"
[[ $(grep -Fc 'link_zsh || return 1' utils/symlinks) -eq 3 ]] || fail "Zsh must be linked on FreeBSD, Arch, and Termux"
grep -Fq 'freebsd) system_target="/usr/local/etc/zshenv"' utils/symlinks || fail "FreeBSD Zsh system startup path is missing"
grep -Fq 'arch) system_target="/etc/zshenv"' utils/symlinks || fail "Arch Zsh system startup path is missing"
grep -Fq 'termux) system_target="${PREFIX:-/data/data/com.termux/files/usr}/etc/zshenv"' utils/symlinks || fail "Termux Zsh system startup path is missing"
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
[[ $(grep -Fc 'link_tmux || return 1' utils/symlinks) -eq 3 ]] || fail "tmux must be linked on FreeBSD, Arch, and Termux"
grep -Fq '[ -n "$PREFIX" ] && [ -x "$PREFIX/bin/zsh" ]' config/tmux/tmux.conf || fail "tmux must select Termux's Zsh path"
grep -Fq 'XDG_CONFIG_HOME:-$HOME/.config}/tmux/copy.sh' config/tmux/tmux.conf || fail "tmux clipboard helper must use XDG_CONFIG_HOME"
grep -A 8 '^TERMUX_PACKAGES=' utils/packages | grep -Fq 'tmux' || fail "Termux tmux package is missing"
grep -Fq '[[ "$CONFIG_HOME" == /* ]] || CONFIG_HOME="$HOME/.config"' utils/symlinks || fail "Installer must normalize XDG_CONFIG_HOME"
grep -Fq '# BEGIN dotfiles: Bash login shell' utils/symlinks || fail "Bash login shells must load .bashrc"
grep -Fq 'prepare_tool_config_dir "$source_dir" "$dest_dir" "$source_dir" || return 1' utils/symlinks || fail "tmux must not write through an unmanaged config symlink"
grep -Fq 'Skipping standalone Vim configuration; Vim is not installed' utils/symlinks || fail "Termux must skip the uninstalled standalone Vim config"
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
for tool in bat cargo docker environment fastfetch fd fzf git lsd neovim packages ripgrep starship termux visuals yap zoxide; do
	[[ -d "config/tools/$tool" ]] || fail "Missing central tool directory: $tool"
done

# Tool configuration must have one canonical home, not shell-specific copies
# or top-level compatibility symlinks.
[[ ! -e config/bash/git ]] || fail "Git must not be stored under config/bash"
[[ -f config/git/config ]] || fail "Canonical Git config must live in config/git/config"
grep -Fq 'path = config.local' config/git/config || fail "Git must include the untracked machine-local config"
grep -Fq 'local source_dir="$CONFIG_DIR/git"' utils/symlinks || fail "Git config linker must use config/git"
grep -Fq 'mv -- "$HOME/.gitconfig" "$dest_dir/config.local"' utils/symlinks || fail "Git linker must migrate the old home config safely"
grep -Fq 'delta --version' utils/symlinks || fail "Git linker must validate the Delta executable before enabling it"
grep -Fq 'git config --file "$dest_dir/config.local" core.pager delta' utils/symlinks || fail "Git linker must configure the verified Git Delta pager"
grep -Fq 'git-delta' utils/packages || fail "Git Delta package must be included in supported package manifests"
grep -Fq 'local source_path="$CONFIG_DIR/tools"' utils/symlinks || fail "Git shell adapters must remain under the shared tool integration tree"
[[ ! -e config/bash/git/setup ]] || fail "Obsolete Bash Git setup wrapper must be removed"
for legacy in bat fastfetch lsd; do
	[[ ! -e "config/$legacy" && ! -L "config/$legacy" ]] || fail "Duplicate config/$legacy path must be removed"
done
grep -Fq 'Each CLI tool owns exactly one directory here' config/tools/README.md || fail "Canonical tool ownership must be documented"
grep -Fq 'There are no' config/tools/README.md || fail "Legacy compatibility paths must be documented as removed"
grep -Fq 'zsh-autosuggestions' config/zsh/plugins.zsh || fail "Portable Zsh autosuggestions fallback is missing"
grep -Fq 'zsh-syntax-highlighting' config/zsh/plugins.zsh || fail "Portable Zsh syntax-highlighting fallback is missing"

pass "Platform package and dotfile manifests"

python3 - <<'PY'
import json
import tomllib
from pathlib import Path

root = Path(".")
launcher_init = (root / "config/launcher/integrations/hyprland/init.lua").read_text()
launcher_apps = json.loads((root / "config/launcher/config/apps.json").read_text())["applications"]
if 'SUPER + SHIFT + Q' not in launcher_init or 'launcherctl" sessions' not in launcher_init:
    raise SystemExit("Sessions menu keybinding is missing")
if not (root / "config/launcher/bin/sessions").is_file():
    raise SystemExit("Sessions menu script is missing")
palette = tomllib.loads((root / "config/theme/minmax-phosphor/colors.toml").read_text())
canonical = {
    "background": "#202A21",
    "black": "#090d08",
    "foreground": "#9acb78",
    "bright": "#c4e6a0",
    "mid": "#79a85b",
    "dim": "#58734a",
    "muted": "#344b32",
    "accent": "#d6a45d",
    "accent_bright": "#efc477",
    "string": "#b6bd78",
    "red": "#d97968",
    "bright_red": "#ef9888",
}
for key, value in canonical.items():
    if palette.get(key, "").lower() != value.lower():
        raise SystemExit(f"Canonical Minmax Phosphor color mismatch: {key}")
properties = {}

for line in (root / "config/termux/colors.properties").read_text().splitlines():
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    key, value = line.split("=", 1)
    properties[key.strip()] = value.strip()

mapping = {
    "background": "background",
    "foreground": "foreground",
    "cursor": "bright",
    "color0": "black",
    "color1": "red",
    "color2": "mid",
    "color3": "accent",
    "color4": "dim",
    "color5": "color5",
    "color6": "color6",
    "color7": "foreground",
    "color8": "muted",
    "color9": "bright_red",
    "color10": "bright",
    "color11": "accent_bright",
    "color12": "mid",
    "color13": "color13",
    "color14": "color14",
    "color15": "bright",
}

for termux_key, palette_key in mapping.items():
    actual = properties.get(termux_key)
    expected = palette.get(palette_key)
    if actual is None or actual.lower() != expected.lower():
        raise SystemExit(
            f"Termux palette mismatch: {termux_key}={actual!r}, "
            f"expected {expected!r} from {palette_key}"
        )

def strip_jsonc_comments(source):
    output = []
    in_string = False
    escaped = False
    index = 0

    while index < len(source):
        char = source[index]
        if in_string:
            output.append(char)
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
            index += 1
        elif char == '"':
            in_string = True
            output.append(char)
            index += 1
        elif source.startswith("//", index):
            while index < len(source) and source[index] != "\n":
                index += 1
        else:
            output.append(char)
            index += 1

    return "".join(output)

fastfetch = json.loads(
    strip_jsonc_comments((root / "config/tools/fastfetch/config/config.termux.jsonc").read_text())
)
logo = fastfetch.get("logo", {})

if logo.get("type") != "file-raw":
    raise SystemExit("Termux Fastfetch must use the raw-text logo backend")
if logo.get("source") != "~/.config/fastfetch/logo-termux.txt":
    raise SystemExit("Termux Fastfetch must use the platform-specific XDG logo path")
if not (root / "config/tools/fastfetch/config/logo-termux.txt").is_file():
    raise SystemExit("Termux Fastfetch raw logo source is missing")

# Verify the Minmax Phosphor port is installed and selected by each app.
import plistlib

bat_theme = plistlib.loads((root / "config/tools/bat/config/themes/Minmax-Phosphor.tmTheme").read_bytes())
if bat_theme.get("name") != "Minmax Phosphor":
    raise SystemExit("bat theme is not named Minmax Phosphor")
bat_base = bat_theme["settings"][0]["settings"]
if bat_base.get("foreground") != "#9acb78" or bat_base.get("background") != "#202A21":
    raise SystemExit("bat base colors do not match Minmax Phosphor")

for path in ("config/tools/bat/shared.sh", "config/tools/environment/fish.fish"):
    if 'BAT_THEME "Minmax-Phosphor"' not in (root / path).read_text() and 'BAT_THEME="Minmax-Phosphor"' not in (root / path).read_text():
        raise SystemExit(f"bat theme is not selected in {path}")

fzf_defaults = (root / "config/tools/fzf/defaults").read_text()
for color in ("#9acb78", "#c4e6a0", "#344b32", "bg:#202A21", "gutter:#202A21"):
    if color not in fzf_defaults:
        raise SystemExit(f"Canonical FZF defaults are missing {color}")
if "gutter:-1" in fzf_defaults:
    raise SystemExit("Canonical FZF gutter must use the opaque Minmax background")

for path in ("config/tools/fzf/shared.sh", "config/tools/fzf/fish.fish"):
    if "tools/fzf/defaults" not in (root / path).read_text():
        raise SystemExit(f"FZF shell adapter does not read the shared defaults file: {path}")

for path in ("config/launcher/config/fzf/theme.sh", "config/zplay/zplay"):
    source = (root / path).read_text()
    if "dotfiles/tools/fzf/defaults" not in source or "FZF_DEFAULT_OPTS" not in source:
        raise SystemExit(f"{path} must load the canonical FZF defaults")
    if "--color=" in source:
        raise SystemExit(f"{path} must not duplicate the canonical FZF color palette")

launcherctl = (root / "config/launcher/bin/launcherctl").read_text()
launcher_kitty = (root / "config/launcher/kitty.conf").read_text()
kitty_config = (root / "config/kitty/kitty.conf").read_text()
if "map ctrl+/ send_text all \\x1f" not in kitty_config:
    raise SystemExit("Kitty must forward Ctrl+/ as Ctrl-_ for the Neovim Codex toggle")
launcher_fzf = (root / "config/launcher/config/fzf/theme.sh").read_text()
zplay = (root / "config/zplay/zplay").read_text()
if "--override background_opacity=1.0" not in launcherctl or "background_opacity=0.88" in launcherctl:
    raise SystemExit("Launcher Kitty window must be fully opaque")
if "background_opacity 1.0" not in launcher_kitty or "background_opacity 1.0" not in kitty_config:
    raise SystemExit("Launcher and main Kitty configurations must use opaque backgrounds")
if "gutter:#202A21" not in fzf_defaults or "gutter:-1" in fzf_defaults:
    raise SystemExit("Shared FZF defaults must use the opaque Minmax gutter")

preview = (root / "config/zplay/preview.sh").read_text()
if "38;2;196;230;160" not in preview or "38;2;214;164;93" not in preview or "1;36m" in preview:
    raise SystemExit("zplay preview does not use Minmax Phosphor ANSI colors")

waybar = (root / "config/waybar/style.css").read_text()
if "#c4e6a0" not in waybar or "#ffffff" in waybar:
    raise SystemExit("Waybar contains colors outside the Minmax Phosphor palette")
if "background-color: #202A21;" not in waybar:
    raise SystemExit("Waybar surface does not match the Neovim background")

hypr = (root / "config/hypr/modules/appearance.lua").read_text()
if "rgba(79a85bff)" not in hypr or "rgba(c4e6a0ff)" not in hypr or "rgba(58734a99)" not in hypr:
    raise SystemExit("Hyprland borders do not use Minmax Phosphor")

nvim_theme = (root / "config/nvim/lua/core/theme.lua").read_text()
if 'apply("minmax-phosphor")' not in nvim_theme:
    raise SystemExit("Neovim does not default to Minmax Phosphor")
if '{ name = "minmax-phosphor", repo = "soulz3r/minmax.nvim", priority = 1000 }' not in nvim_theme:
    raise SystemExit("Minmax must be registered with colorscheme priority")
if 'theme.name ~= "minmax-phosphor"' not in nvim_theme:
    raise SystemExit("Minmax must load eagerly before startup theme selection")
if "CVIMOpaqueSurfaces" in nvim_theme or "opaque_surfaces" in nvim_theme:
    raise SystemExit("Neovim must not override colorscheme-owned editor surface highlights")

ui_colors = (root / "config/nvim/lua/ui/colors.lua").read_text()
if "if is_unset(group)" not in ui_colors:
    raise SystemExit("Neovim UI fallbacks must preserve highlights supplied by the active colorscheme")

# Standalone Vim must use the native Minmax port, not a different colorscheme.
vimrc = (root / "config/vim/vimrc").read_text()
vim_theme = (root / "config/vim/colors/minmax-phosphor.vim").read_text()
if "colorscheme minmax-phosphor" not in vimrc:
    raise SystemExit("Standalone Vim does not default to Minmax Phosphor")
if "hi cStatement" not in vim_theme or "hi cppType" not in vim_theme:
    raise SystemExit("Vim Minmax colorscheme is missing C/C++ syntax groups")
for color in ("#202A21", "#090d08", "#9acb78", "#c4e6a0", "#79a85b",
              "#58734a", "#344b32", "#d6a45d", "#efc477",
              "#b6bd78", "#d97968"):
    if color.lower() not in vim_theme.lower():
        raise SystemExit(f"Vim Minmax colorscheme is missing palette color {color}")

# Other terminal tools must retain the same canonical palette mapping.
kitty = (root / "config/kitty/minmax-phosphor.conf").read_text()
starship = (root / "config/tools/starship/starship.toml").read_text()
launcher_yazi = (root / "config/launcher/yazi/theme.toml").read_text()
if "background #202A21" not in kitty or "tab_bar_background      #202A21" not in kitty or "foreground #9acb78" not in kitty:
    raise SystemExit("Kitty surface does not match the Neovim Minmax background")
if "#9acb78" not in starship or "#d97968" not in starship:
    raise SystemExit("Starship does not use Minmax Phosphor")
if "#202A21" not in launcher_yazi or "#9acb78" not in launcher_yazi:
    raise SystemExit("Launcher Yazi does not use Minmax Phosphor")
if 'inactive = { fg = "#58734a", bg = "#202A21" }' not in launcher_yazi or 'overall = { fg = "#9acb78", bg = "#202A21" }' not in launcher_yazi:
    raise SystemExit("Launcher Yazi panels must use the Neovim background")
if 'fg = "#202A21"' in launcher_yazi or 'fg = "#090d08"' not in launcher_yazi:
    raise SystemExit("Launcher Yazi accent text must use Minmax black (#090d08)")
cliamp = tomllib.loads((root / "config/cliamp/config.toml").read_text())
if cliamp.get("theme") != "minmax-phosphor":
    raise SystemExit("CLIamp does not select Minmax Phosphor")

print("PASS Minmax Phosphor application themes")
print("PASS Termux palette matches canonical Minmax Phosphor TOML")
print("PASS Termux Fastfetch JSONC and Chafa logo configuration")
PY

pass "Theme and Termux Fastfetch consistency"



python3 - <<'PY'
import tomllib
from pathlib import Path

root = Path(".")
config = tomllib.loads((root / "config/codex/config.toml").read_text())
if config.get("approval_policy") != "on-request":
    raise SystemExit("Codex must retain interactive approval")
if config.get("sandbox_mode") != "workspace-write":
    raise SystemExit("Codex must use workspace-write sandboxing")
if config.get("shell_environment_policy", {}).get("ignore_default_excludes") is not False:
    raise SystemExit("Codex environment secret filtering must remain enabled")

for skill in ("c-development", "terminal-tools", "dotfiles"):
    source = (root / "config/codex/skills" / skill / "SKILL.md").read_text()
    if not source.startswith("---\n") or "\nname: " not in source or "\ndescription: " not in source:
        raise SystemExit(f"Codex skill metadata is incomplete: {skill}")

rules = (root / "config/codex/rules/default.rules").read_text()
if "prefix_rule(" not in rules or 'decision = "prompt"' not in rules:
    raise SystemExit("Codex destructive-command rules are missing")

print("PASS Codex TOML, skills, and command rules")
PY

bash tests/codex-linking.sh || fail "Codex linking and state-preservation tests"
pass "Codex config and linking"

grep -Fq 'pkg install -U -n -y "$package"' utils/installs || fail "FreeBSD dependency checks must not refresh the repository for every package"
grep -Fq 'pkg install -U -y "${safe_packages[@]}"' utils/installs || fail "FreeBSD batch install must reuse the refreshed repository catalogue"
grep -Fq 'llvm19 cmake gmake ninja pkgconf tree-sitter-cli' utils/packages || fail "FreeBSD package list must not request the unrelated fmt development library"
grep -Fq 'zsh-completions zsh-syntax-highlighting bash-completion zoxide starship shfmt' utils/packages || fail "FreeBSD package list must include shfmt for shell formatting"

grep -Fq 'vim kitty tmux xclip fastfetch fzf ripgrep fd bat yazi lazygit' utils/packages || fail "FreeBSD package list must include the native Kitty package"
grep -Fq 'include kitty-${KITTY_OS}.conf' config/kitty/kitty.conf || fail "Kitty must select an OS-specific configuration fragment"
grep -Fq 'custom_shaders phosphor-motion' config/kitty/kitty-linux.conf || fail "Linux Kitty config must retain the phosphor shader"
if grep -Fq 'custom_shaders' config/kitty/kitty-bsd.conf; then fail "FreeBSD Kitty config must not require the optional custom shader build"; fi
# Duplicate installer/shell checks are covered by the canonical assertions near the top of this file.
bash tests/bash-linking.sh || fail "Bash XDG linking and startup"
grep -Fq 'for module in "$DOTFILES_TOOLS_DIR"/*/zsh.zsh(N)' config/zsh/.zshrc || fail "Zsh must load Zsh tool adapters"
grep -Fq '/*/fish*.fish' config/fish/conf.d/tools.fish || fail "Fish must load tool-owned Fish adapters"
[[ $(grep -Fc 'link_zsh || return 1' utils/symlinks) -eq 3 ]] || fail "Zsh must be linked on FreeBSD, Arch, and Termux"
grep -Fq 'freebsd) system_target="/usr/local/etc/zshenv"' utils/symlinks || fail "FreeBSD Zsh system startup path is missing"
grep -Fq 'arch) system_target="/etc/zshenv"' utils/symlinks || fail "Arch Zsh system startup path is missing"
grep -Fq 'termux) system_target="${PREFIX:-/data/data/com.termux/files/usr}/etc/zshenv"' utils/symlinks || fail "Termux Zsh system startup path is missing"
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
[[ $(grep -Fc 'link_tmux || return 1' utils/symlinks) -eq 3 ]] || fail "tmux must be linked on FreeBSD, Arch, and Termux"
grep -Fq '[ -n "$PREFIX" ] && [ -x "$PREFIX/bin/zsh" ]' config/tmux/tmux.conf || fail "tmux must select Termux's Zsh path"
grep -Fq 'XDG_CONFIG_HOME:-$HOME/.config}/tmux/copy.sh' config/tmux/tmux.conf || fail "tmux clipboard helper must use XDG_CONFIG_HOME"
grep -A 8 '^TERMUX_PACKAGES=' utils/packages | grep -Fq 'tmux' || fail "Termux tmux package is missing"
grep -Fq '[[ "$CONFIG_HOME" == /* ]] || CONFIG_HOME="$HOME/.config"' utils/symlinks || fail "Installer must normalize XDG_CONFIG_HOME"
grep -Fq '# BEGIN dotfiles: Bash login shell' utils/symlinks || fail "Bash login shells must load .bashrc"
grep -Fq 'prepare_tool_config_dir "$source_dir" "$dest_dir" "$source_dir" || return 1' utils/symlinks || fail "tmux must not write through an unmanaged config symlink"
grep -Fq 'Skipping standalone Vim configuration; Vim is not installed' utils/symlinks || fail "Termux must skip the uninstalled standalone Vim config"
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
for tool in bat cargo docker environment fastfetch fd fzf git lsd neovim packages ripgrep starship termux visuals yap zoxide; do
	[[ -d "config/tools/$tool" ]] || fail "Missing central tool directory: $tool"
done

# Tool configuration must have one canonical home, not shell-specific copies
# or top-level compatibility symlinks.
[[ ! -e config/bash/git ]] || fail "Git must not be stored under config/bash"
[[ -f config/git/config ]] || fail "Canonical Git config must live in config/git/config"
grep -Fq 'path = config.local' config/git/config || fail "Git must include the untracked machine-local config"
grep -Fq 'local source_dir="$CONFIG_DIR/git"' utils/symlinks || fail "Git config linker must use config/git"
grep -Fq 'mv -- "$HOME/.gitconfig" "$dest_dir/config.local"' utils/symlinks || fail "Git linker must migrate the old home config safely"
grep -Fq 'delta --version' utils/symlinks || fail "Git linker must validate the Delta executable before enabling it"
grep -Fq 'git config --file "$dest_dir/config.local" core.pager delta' utils/symlinks || fail "Git linker must configure the verified Git Delta pager"
grep -Fq 'git-delta' utils/packages || fail "Git Delta package must be included in supported package manifests"
grep -Fq 'local source_path="$CONFIG_DIR/tools"' utils/symlinks || fail "Git shell adapters must remain under the shared tool integration tree"
[[ ! -e config/bash/git/setup ]] || fail "Obsolete Bash Git setup wrapper must be removed"
for legacy in bat fastfetch lsd; do
	[[ ! -e "config/$legacy" && ! -L "config/$legacy" ]] || fail "Duplicate config/$legacy path must be removed"
done
grep -Fq 'Each CLI tool owns exactly one directory here' config/tools/README.md || fail "Canonical tool ownership must be documented"
grep -Fq 'There are no' config/tools/README.md || fail "Legacy compatibility paths must be documented as removed"
grep -Fq 'zsh-autosuggestions' config/zsh/plugins.zsh || fail "Portable Zsh autosuggestions fallback is missing"
grep -Fq 'zsh-syntax-highlighting' config/zsh/plugins.zsh || fail "Portable Zsh syntax-highlighting fallback is missing"

pass "Platform package and dotfile manifests"

python3 - <<'PY'
import json
import tomllib
from pathlib import Path

root = Path(".")
launcher_init = (root / "config/launcher/integrations/hyprland/init.lua").read_text()
launcher_apps = json.loads((root / "config/launcher/config/apps.json").read_text())["applications"]
if 'SUPER + SHIFT + Q' not in launcher_init or 'launcherctl" sessions' not in launcher_init:
    raise SystemExit("Sessions menu keybinding is missing")
if not (root / "config/launcher/bin/sessions").is_file():
    raise SystemExit("Sessions menu script is missing")
palette = tomllib.loads((root / "config/theme/minmax-phosphor/colors.toml").read_text())
canonical = {
    "background": "#202A21",
    "black": "#090d08",
    "foreground": "#9acb78",
    "bright": "#c4e6a0",
    "mid": "#79a85b",
    "dim": "#58734a",
    "muted": "#344b32",
    "accent": "#d6a45d",
    "accent_bright": "#efc477",
    "string": "#b6bd78",
    "red": "#d97968",
    "bright_red": "#ef9888",
}
for key, value in canonical.items():
    if palette.get(key, "").lower() != value.lower():
        raise SystemExit(f"Canonical Minmax Phosphor color mismatch: {key}")
properties = {}

for line in (root / "config/termux/colors.properties").read_text().splitlines():
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    key, value = line.split("=", 1)
    properties[key.strip()] = value.strip()

mapping = {
    "background": "background",
    "foreground": "foreground",
    "cursor": "bright",
    "color0": "black",
    "color1": "red",
    "color2": "mid",
    "color3": "accent",
    "color4": "dim",
    "color5": "color5",
    "color6": "color6",
    "color7": "foreground",
    "color8": "muted",
    "color9": "bright_red",
    "color10": "bright",
    "color11": "accent_bright",
    "color12": "mid",
    "color13": "color13",
    "color14": "color14",
    "color15": "bright",
}

for termux_key, palette_key in mapping.items():
    actual = properties.get(termux_key)
    expected = palette.get(palette_key)
    if actual is None or actual.lower() != expected.lower():
        raise SystemExit(
            f"Termux palette mismatch: {termux_key}={actual!r}, "
            f"expected {expected!r} from {palette_key}"
        )

def strip_jsonc_comments(source):
    output = []
    in_string = False
    escaped = False
    index = 0

    while index < len(source):
        char = source[index]
        if in_string:
            output.append(char)
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
            index += 1
        elif char == '"':
            in_string = True
            output.append(char)
            index += 1
        elif source.startswith("//", index):
            while index < len(source) and source[index] != "\n":
                index += 1
        else:
            output.append(char)
            index += 1

    return "".join(output)

fastfetch = json.loads(
    strip_jsonc_comments((root / "config/tools/fastfetch/config/config.termux.jsonc").read_text())
)
logo = fastfetch.get("logo", {})

if logo.get("type") != "file-raw":
    raise SystemExit("Termux Fastfetch must use the raw-text logo backend")
if logo.get("source") != "~/.config/fastfetch/logo-termux.txt":
    raise SystemExit("Termux Fastfetch must use the platform-specific XDG logo path")
if not (root / "config/tools/fastfetch/config/logo-termux.txt").is_file():
    raise SystemExit("Termux Fastfetch raw logo source is missing")

# Verify the Minmax Phosphor port is installed and selected by each app.
import plistlib

bat_theme = plistlib.loads((root / "config/tools/bat/config/themes/Minmax-Phosphor.tmTheme").read_bytes())
if bat_theme.get("name") != "Minmax Phosphor":
    raise SystemExit("bat theme is not named Minmax Phosphor")
bat_base = bat_theme["settings"][0]["settings"]
if bat_base.get("foreground") != "#9acb78" or bat_base.get("background") != "#202A21":
    raise SystemExit("bat base colors do not match Minmax Phosphor")

for path in ("config/tools/bat/shared.sh", "config/tools/environment/fish.fish"):
    if 'BAT_THEME "Minmax-Phosphor"' not in (root / path).read_text() and 'BAT_THEME="Minmax-Phosphor"' not in (root / path).read_text():
        raise SystemExit(f"bat theme is not selected in {path}")

fzf_defaults = (root / "config/tools/fzf/defaults").read_text()
for color in ("#9acb78", "#c4e6a0", "#344b32", "bg:#202A21", "gutter:#202A21"):
    if color not in fzf_defaults:
        raise SystemExit(f"Canonical FZF defaults are missing {color}")
if "gutter:-1" in fzf_defaults:
    raise SystemExit("Canonical FZF gutter must use the opaque Minmax background")

for path in ("config/tools/fzf/shared.sh", "config/tools/fzf/fish.fish"):
    if "tools/fzf/defaults" not in (root / path).read_text():
        raise SystemExit(f"FZF shell adapter does not read the shared defaults file: {path}")

for path in ("config/launcher/config/fzf/theme.sh", "config/zplay/zplay"):
    source = (root / path).read_text()
    if "dotfiles/tools/fzf/defaults" not in source or "FZF_DEFAULT_OPTS" not in source:
        raise SystemExit(f"{path} must load the canonical FZF defaults")
    if "--color=" in source:
        raise SystemExit(f"{path} must not duplicate the canonical FZF color palette")

launcherctl = (root / "config/launcher/bin/launcherctl").read_text()
launcher_kitty = (root / "config/launcher/kitty.conf").read_text()
kitty_config = (root / "config/kitty/kitty.conf").read_text()
if "map ctrl+/ send_text all \\x1f" not in kitty_config:
    raise SystemExit("Kitty must forward Ctrl+/ as Ctrl-_ for the Neovim Codex toggle")
launcher_fzf = (root / "config/launcher/config/fzf/theme.sh").read_text()
zplay = (root / "config/zplay/zplay").read_text()
if "--override background_opacity=1.0" not in launcherctl or "background_opacity=0.88" in launcherctl:
    raise SystemExit("Launcher Kitty window must be fully opaque")
if "background_opacity 1.0" not in launcher_kitty or "background_opacity 1.0" not in kitty_config:
    raise SystemExit("Launcher and main Kitty configurations must use opaque backgrounds")
if "gutter:#202A21" not in fzf_defaults or "gutter:-1" in fzf_defaults:
    raise SystemExit("Shared FZF defaults must use the opaque Minmax gutter")

preview = (root / "config/zplay/preview.sh").read_text()
if "38;2;196;230;160" not in preview or "38;2;214;164;93" not in preview or "1;36m" in preview:
    raise SystemExit("zplay preview does not use Minmax Phosphor ANSI colors")

waybar = (root / "config/waybar/style.css").read_text()
if "#c4e6a0" not in waybar or "#ffffff" in waybar:
    raise SystemExit("Waybar contains colors outside the Minmax Phosphor palette")
if "background-color: #202A21;" not in waybar:
    raise SystemExit("Waybar surface does not match the Neovim background")

hypr = (root / "config/hypr/modules/appearance.lua").read_text()
if "rgba(79a85bff)" not in hypr or "rgba(c4e6a0ff)" not in hypr or "rgba(58734a99)" not in hypr:
    raise SystemExit("Hyprland borders do not use Minmax Phosphor")

nvim_theme = (root / "config/nvim/lua/core/theme.lua").read_text()
if 'apply("minmax-phosphor")' not in nvim_theme:
    raise SystemExit("Neovim does not default to Minmax Phosphor")
if '{ name = "minmax-phosphor", repo = "soulz3r/minmax.nvim", priority = 1000 }' not in nvim_theme:
    raise SystemExit("Minmax must be registered with colorscheme priority")
if 'theme.name ~= "minmax-phosphor"' not in nvim_theme:
    raise SystemExit("Minmax must load eagerly before startup theme selection")
if "CVIMOpaqueSurfaces" in nvim_theme or "opaque_surfaces" in nvim_theme:
    raise SystemExit("Neovim must not override colorscheme-owned editor surface highlights")

ui_colors = (root / "config/nvim/lua/ui/colors.lua").read_text()
if "if is_unset(group)" not in ui_colors:
    raise SystemExit("Neovim UI fallbacks must preserve highlights supplied by the active colorscheme")

# Standalone Vim must use the native Minmax port, not a different colorscheme.
vimrc = (root / "config/vim/vimrc").read_text()
vim_theme = (root / "config/vim/colors/minmax-phosphor.vim").read_text()
if "colorscheme minmax-phosphor" not in vimrc:
    raise SystemExit("Standalone Vim does not default to Minmax Phosphor")
if "hi cStatement" not in vim_theme or "hi cppType" not in vim_theme:
    raise SystemExit("Vim Minmax colorscheme is missing C/C++ syntax groups")
for color in ("#202A21", "#090d08", "#9acb78", "#c4e6a0", "#79a85b",
              "#58734a", "#344b32", "#d6a45d", "#efc477",
              "#b6bd78", "#d97968"):
    if color.lower() not in vim_theme.lower():
        raise SystemExit(f"Vim Minmax colorscheme is missing palette color {color}")

# Other terminal tools must retain the same canonical palette mapping.
kitty = (root / "config/kitty/minmax-phosphor.conf").read_text()
starship = (root / "config/tools/starship/starship.toml").read_text()
launcher_yazi = (root / "config/launcher/yazi/theme.toml").read_text()
if "background #202A21" not in kitty or "tab_bar_background      #202A21" not in kitty or "foreground #9acb78" not in kitty:
    raise SystemExit("Kitty surface does not match the Neovim Minmax background")
if "#9acb78" not in starship or "#d97968" not in starship:
    raise SystemExit("Starship does not use Minmax Phosphor")
if "#202A21" not in launcher_yazi or "#9acb78" not in launcher_yazi:
    raise SystemExit("Launcher Yazi does not use Minmax Phosphor")
if 'inactive = { fg = "#58734a", bg = "#202A21" }' not in launcher_yazi or 'overall = { fg = "#9acb78", bg = "#202A21" }' not in launcher_yazi:
    raise SystemExit("Launcher Yazi panels must use the Neovim background")
if 'fg = "#202A21"' in launcher_yazi or 'fg = "#090d08"' not in launcher_yazi:
    raise SystemExit("Launcher Yazi accent text must use Minmax black (#090d08)")
cliamp = tomllib.loads((root / "config/cliamp/config.toml").read_text())
if cliamp.get("theme") != "minmax-phosphor":
    raise SystemExit("CLIamp does not select Minmax Phosphor")

print("PASS Minmax Phosphor application themes")
print("PASS Termux palette matches canonical Minmax Phosphor TOML")
print("PASS Termux Fastfetch JSONC and Chafa logo configuration")
PY

pass "Theme and Termux Fastfetch consistency"



python3 - <<'PY'
import tomllib
from pathlib import Path

root = Path(".")
config = tomllib.loads((root / "config/codex/config.toml").read_text())
if config.get("approval_policy") != "on-request":
    raise SystemExit("Codex must retain interactive approval")
if config.get("sandbox_mode") != "workspace-write":
    raise SystemExit("Codex must use workspace-write sandboxing")
if config.get("shell_environment_policy", {}).get("ignore_default_excludes") is not False:
    raise SystemExit("Codex environment secret filtering must remain enabled")

for skill in ("c-development", "terminal-tools", "dotfiles"):
    source = (root / "config/codex/skills" / skill / "SKILL.md").read_text()
    if not source.startswith("---\n") or "\nname: " not in source or "\ndescription: " not in source:
        raise SystemExit(f"Codex skill metadata is incomplete: {skill}")

rules = (root / "config/codex/rules/default.rules").read_text()
if "prefix_rule(" not in rules or 'decision = "prompt"' not in rules:
    raise SystemExit("Codex destructive-command rules are missing")

print("PASS Codex TOML, skills, and command rules")
PY

bash tests/codex-linking.sh || fail "Codex linking and state-preservation tests"
pass "Codex config and linking"

grep -Fq 'pkg install -U -n -y "$package"' utils/installs || fail "FreeBSD dependency checks must not refresh the repository for every package"
grep -Fq 'pkg install -U -y "${safe_packages[@]}"' utils/installs || fail "FreeBSD batch install must reuse the refreshed repository catalogue"
grep -Fq 'llvm19 cmake gmake ninja pkgconf tree-sitter-cli' utils/packages || fail "FreeBSD package list must not request the unrelated fmt development library"
grep -Fq 'zsh-completions zsh-syntax-highlighting bash-completion zoxide starship shfmt' utils/packages || fail "FreeBSD package list must include shfmt for shell formatting"

grep -Fq 'vim kitty tmux xclip fastfetch fzf ripgrep fd bat yazi lazygit' utils/packages || fail "FreeBSD package list must include the native Kitty package"
grep -Fq 'include kitty-${KITTY_OS}.conf' config/kitty/kitty.conf || fail "Kitty must select an OS-specific configuration fragment"
grep -Fq 'custom_shaders phosphor-motion' config/kitty/kitty-linux.conf || fail "Linux Kitty config must retain the phosphor shader"
if grep -Fq 'custom_shaders' config/kitty/kitty-bsd.conf; then fail "FreeBSD Kitty config must not require the optional custom shader build"; fi
# Duplicate installer assertion is covered by the check near the top of this file.
bash tests/bash-linking.sh || fail "Bash XDG linking and startup"
grep -Fq 'for module in "$DOTFILES_TOOLS_DIR"/*/zsh.zsh(N)' config/zsh/.zshrc || fail "Zsh must load Zsh tool adapters"
grep -Fq '/*/fish*.fish' config/fish/conf.d/tools.fish || fail "Fish must load tool-owned Fish adapters"
[[ $(grep -Fc 'link_zsh || return 1' utils/symlinks) -eq 3 ]] || fail "Zsh must be linked on FreeBSD, Arch, and Termux"
grep -Fq 'freebsd) system_target="/usr/local/etc/zshenv"' utils/symlinks || fail "FreeBSD Zsh system startup path is missing"
grep -Fq 'arch) system_target="/etc/zshenv"' utils/symlinks || fail "Arch Zsh system startup path is missing"
grep -Fq 'termux) system_target="${PREFIX:-/data/data/com.termux/files/usr}/etc/zshenv"' utils/symlinks || fail "Termux Zsh system startup path is missing"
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
[[ $(grep -Fc 'link_tmux || return 1' utils/symlinks) -eq 3 ]] || fail "tmux must be linked on FreeBSD, Arch, and Termux"
grep -Fq '[ -n "$PREFIX" ] && [ -x "$PREFIX/bin/zsh" ]' config/tmux/tmux.conf || fail "tmux must select Termux's Zsh path"
grep -Fq 'XDG_CONFIG_HOME:-$HOME/.config}/tmux/copy.sh' config/tmux/tmux.conf || fail "tmux clipboard helper must use XDG_CONFIG_HOME"
grep -A 8 '^TERMUX_PACKAGES=' utils/packages | grep -Fq 'tmux' || fail "Termux tmux package is missing"
grep -Fq '[[ "$CONFIG_HOME" == /* ]] || CONFIG_HOME="$HOME/.config"' utils/symlinks || fail "Installer must normalize XDG_CONFIG_HOME"
grep -Fq '# BEGIN dotfiles: Bash login shell' utils/symlinks || fail "Bash login shells must load .bashrc"
grep -Fq 'prepare_tool_config_dir "$source_dir" "$dest_dir" "$source_dir" || return 1' utils/symlinks || fail "tmux must not write through an unmanaged config symlink"
grep -Fq 'Skipping standalone Vim configuration; Vim is not installed' utils/symlinks || fail "Termux must skip the uninstalled standalone Vim config"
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
for tool in bat cargo docker environment fastfetch fd fzf git lsd neovim packages ripgrep starship termux visuals yap zoxide; do
	[[ -d "config/tools/$tool" ]] || fail "Missing central tool directory: $tool"
done

# Tool configuration must have one canonical home, not shell-specific copies
# or top-level compatibility symlinks.
[[ ! -e config/bash/git ]] || fail "Git must not be stored under config/bash"
[[ -f config/git/config ]] || fail "Canonical Git config must live in config/git/config"
grep -Fq 'path = config.local' config/git/config || fail "Git must include the untracked machine-local config"
grep -Fq 'local source_dir="$CONFIG_DIR/git"' utils/symlinks || fail "Git config linker must use config/git"
grep -Fq 'mv -- "$HOME/.gitconfig" "$dest_dir/config.local"' utils/symlinks || fail "Git linker must migrate the old home config safely"
grep -Fq 'delta --version' utils/symlinks || fail "Git linker must validate the Delta executable before enabling it"
grep -Fq 'git config --file "$dest_dir/config.local" core.pager delta' utils/symlinks || fail "Git linker must configure the verified Git Delta pager"
grep -Fq 'git-delta' utils/packages || fail "Git Delta package must be included in supported package manifests"
grep -Fq 'local source_path="$CONFIG_DIR/tools"' utils/symlinks || fail "Git shell adapters must remain under the shared tool integration tree"
[[ ! -e config/bash/git/setup ]] || fail "Obsolete Bash Git setup wrapper must be removed"
for legacy in bat fastfetch lsd; do
	[[ ! -e "config/$legacy" && ! -L "config/$legacy" ]] || fail "Duplicate config/$legacy path must be removed"
done
grep -Fq 'Each CLI tool owns exactly one directory here' config/tools/README.md || fail "Canonical tool ownership must be documented"
grep -Fq 'There are no' config/tools/README.md || fail "Legacy compatibility paths must be documented as removed"
grep -Fq 'zsh-autosuggestions' config/zsh/plugins.zsh || fail "Portable Zsh autosuggestions fallback is missing"
grep -Fq 'zsh-syntax-highlighting' config/zsh/plugins.zsh || fail "Portable Zsh syntax-highlighting fallback is missing"

pass "Platform package and dotfile manifests"

python3 - <<'PY'
import json
import tomllib
from pathlib import Path

root = Path(".")
launcher_init = (root / "config/launcher/integrations/hyprland/init.lua").read_text()
launcher_apps = json.loads((root / "config/launcher/config/apps.json").read_text())["applications"]
if 'SUPER + SHIFT + Q' not in launcher_init or 'launcherctl" sessions' not in launcher_init:
    raise SystemExit("Sessions menu keybinding is missing")
if not (root / "config/launcher/bin/sessions").is_file():
    raise SystemExit("Sessions menu script is missing")
palette = tomllib.loads((root / "config/theme/minmax-phosphor/colors.toml").read_text())
canonical = {
    "background": "#202A21",
    "black": "#090d08",
    "foreground": "#9acb78",
    "bright": "#c4e6a0",
    "mid": "#79a85b",
    "dim": "#58734a",
    "muted": "#344b32",
    "accent": "#d6a45d",
    "accent_bright": "#efc477",
    "string": "#b6bd78",
    "red": "#d97968",
    "bright_red": "#ef9888",
}
for key, value in canonical.items():
    if palette.get(key, "").lower() != value.lower():
        raise SystemExit(f"Canonical Minmax Phosphor color mismatch: {key}")
properties = {}

for line in (root / "config/termux/colors.properties").read_text().splitlines():
    line = line.strip()
    if not line or line.startswith("#"):
        continue
    key, value = line.split("=", 1)
    properties[key.strip()] = value.strip()

mapping = {
    "background": "background",
    "foreground": "foreground",
    "cursor": "bright",
    "color0": "black",
    "color1": "red",
    "color2": "mid",
    "color3": "accent",
    "color4": "dim",
    "color5": "color5",
    "color6": "color6",
    "color7": "foreground",
    "color8": "muted",
    "color9": "bright_red",
    "color10": "bright",
    "color11": "accent_bright",
    "color12": "mid",
    "color13": "color13",
    "color14": "color14",
    "color15": "bright",
}

for termux_key, palette_key in mapping.items():
    actual = properties.get(termux_key)
    expected = palette.get(palette_key)
    if actual is None or actual.lower() != expected.lower():
        raise SystemExit(
            f"Termux palette mismatch: {termux_key}={actual!r}, "
            f"expected {expected!r} from {palette_key}"
        )

def strip_jsonc_comments(source):
    output = []
    in_string = False
    escaped = False
    index = 0

    while index < len(source):
        char = source[index]
        if in_string:
            output.append(char)
            if escaped:
                escaped = False
            elif char == "\\":
                escaped = True
            elif char == '"':
                in_string = False
            index += 1
        elif char == '"':
            in_string = True
            output.append(char)
            index += 1
        elif source.startswith("//", index):
            while index < len(source) and source[index] != "\n":
                index += 1
        else:
            output.append(char)
            index += 1

    return "".join(output)

fastfetch = json.loads(
    strip_jsonc_comments((root / "config/tools/fastfetch/config/config.termux.jsonc").read_text())
)
logo = fastfetch.get("logo", {})

if logo.get("type") != "file-raw":
    raise SystemExit("Termux Fastfetch must use the raw-text logo backend")
if logo.get("source") != "~/.config/fastfetch/logo-termux.txt":
    raise SystemExit("Termux Fastfetch must use the platform-specific XDG logo path")
if not (root / "config/tools/fastfetch/config/logo-termux.txt").is_file():
    raise SystemExit("Termux Fastfetch raw logo source is missing")

# Verify the Minmax Phosphor port is installed and selected by each app.
import plistlib

bat_theme = plistlib.loads((root / "config/tools/bat/config/themes/Minmax-Phosphor.tmTheme").read_bytes())
if bat_theme.get("name") != "Minmax Phosphor":
    raise SystemExit("bat theme is not named Minmax Phosphor")
bat_base = bat_theme["settings"][0]["settings"]
if bat_base.get("foreground") != "#9acb78" or bat_base.get("background") != "#202A21":
    raise SystemExit("bat base colors do not match Minmax Phosphor")

for path in ("config/tools/bat/shared.sh", "config/tools/environment/fish.fish"):
    if 'BAT_THEME "Minmax-Phosphor"' not in (root / path).read_text() and 'BAT_THEME="Minmax-Phosphor"' not in (root / path).read_text():
        raise SystemExit(f"bat theme is not selected in {path}")

fzf_defaults = (root / "config/tools/fzf/defaults").read_text()
for color in ("#9acb78", "#c4e6a0", "#344b32", "bg:#202A21", "gutter:#202A21"):
    if color not in fzf_defaults:
        raise SystemExit(f"Canonical FZF defaults are missing {color}")
if "gutter:-1" in fzf_defaults:
    raise SystemExit("Canonical FZF gutter must use the opaque Minmax background")

for path in ("config/tools/fzf/shared.sh", "config/tools/fzf/fish.fish"):
    if "tools/fzf/defaults" not in (root / path).read_text():
        raise SystemExit(f"FZF shell adapter does not read the shared defaults file: {path}")

for path in ("config/launcher/config/fzf/theme.sh", "config/zplay/zplay"):
    source = (root / path).read_text()
    if "dotfiles/tools/fzf/defaults" not in source or "FZF_DEFAULT_OPTS" not in source:
        raise SystemExit(f"{path} must load the canonical FZF defaults")
    if "--color=" in source:
        raise SystemExit(f"{path} must not duplicate the canonical FZF color palette")

launcherctl = (root / "config/launcher/bin/launcherctl").read_text()
launcher_kitty = (root / "config/launcher/kitty.conf").read_text()
kitty_config = (root / "config/kitty/kitty.conf").read_text()
if "map ctrl+/ send_text all \\x1f" not in kitty_config:
    raise SystemExit("Kitty must forward Ctrl+/ as Ctrl-_ for the Neovim Codex toggle")
launcher_fzf = (root / "config/launcher/config/fzf/theme.sh").read_text()
zplay = (root / "config/zplay/zplay").read_text()
if "--override background_opacity=1.0" not in launcherctl or "background_opacity=0.88" in launcherctl:
    raise SystemExit("Launcher Kitty window must be fully opaque")
if "background_opacity 1.0" not in launcher_kitty or "background_opacity 1.0" not in kitty_config:
    raise SystemExit("Launcher and main Kitty configurations must use opaque backgrounds")
if "gutter:#202A21" not in fzf_defaults or "gutter:-1" in fzf_defaults:
    raise SystemExit("Shared FZF defaults must use the opaque Minmax gutter")

preview = (root / "config/zplay/preview.sh").read_text()
if "38;2;196;230;160" not in preview or "38;2;214;164;93" not in preview or "1;36m" in preview:
    raise SystemExit("zplay preview does not use Minmax Phosphor ANSI colors")

waybar = (root / "config/waybar/style.css").read_text()
if "#c4e6a0" not in waybar or "#ffffff" in waybar:
    raise SystemExit("Waybar contains colors outside the Minmax Phosphor palette")
if "background-color: #202A21;" not in waybar:
    raise SystemExit("Waybar surface does not match the Neovim background")

hypr = (root / "config/hypr/modules/appearance.lua").read_text()
if "rgba(79a85bff)" not in hypr or "rgba(c4e6a0ff)" not in hypr or "rgba(58734a99)" not in hypr:
    raise SystemExit("Hyprland borders do not use Minmax Phosphor")

nvim_theme = (root / "config/nvim/lua/core/theme.lua").read_text()
if 'apply("minmax-phosphor")' not in nvim_theme:
    raise SystemExit("Neovim does not default to Minmax Phosphor")
if '{ name = "minmax-phosphor", repo = "soulz3r/minmax.nvim", priority = 1000 }' not in nvim_theme:
    raise SystemExit("Minmax must be registered with colorscheme priority")
if 'theme.name ~= "minmax-phosphor"' not in nvim_theme:
    raise SystemExit("Minmax must load eagerly before startup theme selection")
if "CVIMOpaqueSurfaces" in nvim_theme or "opaque_surfaces" in nvim_theme:
    raise SystemExit("Neovim must not override colorscheme-owned editor surface highlights")

ui_colors = (root / "config/nvim/lua/ui/colors.lua").read_text()
if "if is_unset(group)" not in ui_colors:
    raise SystemExit("Neovim UI fallbacks must preserve highlights supplied by the active colorscheme")

# Standalone Vim must use the native Minmax port, not a different colorscheme.
vimrc = (root / "config/vim/vimrc").read_text()
vim_theme = (root / "config/vim/colors/minmax-phosphor.vim").read_text()
if "colorscheme minmax-phosphor" not in vimrc:
    raise SystemExit("Standalone Vim does not default to Minmax Phosphor")
if "hi cStatement" not in vim_theme or "hi cppType" not in vim_theme:
    raise SystemExit("Vim Minmax colorscheme is missing C/C++ syntax groups")
for color in ("#202A21", "#090d08", "#9acb78", "#c4e6a0", "#79a85b",
              "#58734a", "#344b32", "#d6a45d", "#efc477",
              "#b6bd78", "#d97968"):
    if color.lower() not in vim_theme.lower():
        raise SystemExit(f"Vim Minmax colorscheme is missing palette color {color}")

# Other terminal tools must retain the same canonical palette mapping.
kitty = (root / "config/kitty/minmax-phosphor.conf").read_text()
starship = (root / "config/tools/starship/starship.toml").read_text()
launcher_yazi = (root / "config/launcher/yazi/theme.toml").read_text()
if "background #202A21" not in kitty or "tab_bar_background      #202A21" not in kitty or "foreground #9acb78" not in kitty:
    raise SystemExit("Kitty surface does not match the Neovim Minmax background")
if "#9acb78" not in starship or "#d97968" not in starship:
    raise SystemExit("Starship does not use Minmax Phosphor")
if "#202A21" not in launcher_yazi or "#9acb78" not in launcher_yazi:
    raise SystemExit("Launcher Yazi does not use Minmax Phosphor")
if 'inactive = { fg = "#58734a", bg = "#202A21" }' not in launcher_yazi or 'overall = { fg = "#9acb78", bg = "#202A21" }' not in launcher_yazi:
    raise SystemExit("Launcher Yazi panels must use the Neovim background")
if 'fg = "#202A21"' in launcher_yazi or 'fg = "#090d08"' not in launcher_yazi:
    raise SystemExit("Launcher Yazi accent text must use Minmax black (#090d08)")
cliamp = tomllib.loads((root / "config/cliamp/config.toml").read_text())
if cliamp.get("theme") != "minmax-phosphor":
    raise SystemExit("CLIamp does not select Minmax Phosphor")

print("PASS Minmax Phosphor application themes")
print("PASS Termux palette matches canonical Minmax Phosphor TOML")
print("PASS Termux Fastfetch JSONC and Chafa logo configuration")
PY

pass "Theme and Termux Fastfetch consistency"



python3 - <<'PY'
import tomllib
from pathlib import Path

root = Path(".")
config = tomllib.loads((root / "config/codex/config.toml").read_text())
if config.get("approval_policy") != "on-request":
    raise SystemExit("Codex must retain interactive approval")
if config.get("sandbox_mode") != "workspace-write":
    raise SystemExit("Codex must use workspace-write sandboxing")
if config.get("shell_environment_policy", {}).get("ignore_default_excludes") is not False:
    raise SystemExit("Codex environment secret filtering must remain enabled")

for skill in ("c-development", "terminal-tools", "dotfiles"):
    source = (root / "config/codex/skills" / skill / "SKILL.md").read_text()
    if not source.startswith("---\n") or "\nname: " not in source or "\ndescription: " not in source:
        raise SystemExit(f"Codex skill metadata is incomplete: {skill}")

rules = (root / "config/codex/rules/default.rules").read_text()
if "prefix_rule(" not in rules or 'decision = "prompt"' not in rules:
    raise SystemExit("Codex destructive-command rules are missing")

print("PASS Codex TOML, skills, and command rules")
PY

bash tests/codex-linking.sh || fail "Codex linking and state-preservation tests"
pass "Codex config and linking"

grep -Fq 'pkg install -U -n -y "$package"' utils/installs || fail "FreeBSD dependency checks must not refresh the repository for every package"
grep -Fq 'pkg install -U -y "${safe_packages[@]}"' utils/installs || fail "FreeBSD batch install must reuse the refreshed repository catalogue"
grep -Fq 'llvm19 cmake gmake ninja pkgconf tree-sitter-cli' utils/packages || fail "FreeBSD package list must not request the unrelated fmt development library"
grep -Fq 'zsh-completions zsh-syntax-highlighting bash-completion zoxide starship shfmt' utils/packages || fail "FreeBSD package list must include shfmt for shell formatting"

grep -Fq 'vim kitty tmux xclip fastfetch fzf ripgrep fd bat yazi lazygit' utils/packages || fail "FreeBSD package list must include the native Kitty package"
grep -Fq 'include kitty-${KITTY_OS}.conf' config/kitty/kitty.conf || fail "Kitty must select an OS-specific configuration fragment"
grep -Fq 'custom_shaders phosphor-motion' config/kitty/kitty-linux.conf || fail "Linux Kitty config must retain the phosphor shader"
if grep -Fq 'custom_shaders' config/kitty/kitty-bsd.conf; then fail "FreeBSD Kitty config must not require the optional custom shader build"; fi
