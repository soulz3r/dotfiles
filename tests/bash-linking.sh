#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TEMP_ROOT="$(mktemp -d)"
trap 'rm -rf -- "$TEMP_ROOT"' EXIT

export HOME="$TEMP_ROOT/home"
export XDG_CONFIG_HOME="$TEMP_ROOT/config"
mkdir -p "$HOME"
printf '%s\n' 'export USER_BASHRC_MARKER=preserved' >"$HOME/.bashrc"
printf '%s\n' 'export USER_PROFILE_MARKER=preserved' >"$HOME/.profile"

PROJECT_ROOT="$ROOT"
CONFIG_DIR="$ROOT/config"
CONFIG_HOME="$XDG_CONFIG_HOME"
source "$ROOT/utils/common"
source "$ROOT/utils/symlinks"

ask_yes_no() { return 0; }
ui_success() { :; }
ui_info() { :; }
ui_warn() { :; }
ui_error() { printf 'ERROR %s\n' "$*" >&2; }

link_bash

[[ -d "$XDG_CONFIG_HOME/bash" && ! -L "$XDG_CONFIG_HOME/bash" ]] || {
    printf 'Bash XDG directory was not created as a real directory\n' >&2
    exit 1
}
for file in bashrc environment aliases; do
    [[ -L "$XDG_CONFIG_HOME/bash/$file" ]] || {
        printf 'Managed Bash file was not linked: %s\n' "$file" >&2
        exit 1
    }
done
[[ -d "$XDG_CONFIG_HOME/bash/functions" && -L "$XDG_CONFIG_HOME/bash/functions" ]] || exit 1
grep -Fq 'USER_BASHRC_MARKER=preserved' "$HOME/.bashrc" || exit 1
grep -Fq '# BEGIN dotfiles: Bash XDG config' "$HOME/.bashrc" || exit 1
grep -Fq 'USER_PROFILE_MARKER=preserved' "$HOME/.profile" || exit 1
grep -Fq '# BEGIN dotfiles: Bash login shell' "$HOME/.profile" || exit 1

printf '%s\n' 'export USER_LOCAL_BASH_MARKER=loaded' >"$XDG_CONFIG_HOME/bash/local"
bash --noprofile --rcfile "$HOME/.bashrc" -i -c '
    [[ "$USER_BASHRC_MARKER" == preserved ]]
    [[ "$USER_LOCAL_BASH_MARKER" == loaded ]]
' >/dev/null 2>&1

link_bash
[[ "$(grep -Fc '# BEGIN dotfiles: Bash XDG config' "$HOME/.bashrc")" -eq 1 ]] || exit 1
[[ "$(grep -Fc '# BEGIN dotfiles: Bash login shell' "$HOME/.profile")" -eq 1 ]] || exit 1

printf 'PASS Bash XDG linking and startup\n'
