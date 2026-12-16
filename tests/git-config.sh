#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
TEST_ROOT="$(mktemp -d)"
include_source="$ROOT/config/git/config.local"
saved_include="$TEST_ROOT/original-config.local"
if [[ -e "$include_source" || -L "$include_source" ]]; then
    mv -- "$include_source" "$saved_include"
fi
cleanup_git_config_test() {
    rm -f -- "$include_source"
    if [[ -e "$saved_include" || -L "$saved_include" ]]; then mv -- "$saved_include" "$include_source"; fi
    rm -rf -- "$TEST_ROOT"
}
trap cleanup_git_config_test EXIT

export HOME="$TEST_ROOT/home"
export XDG_CONFIG_HOME="$TEST_ROOT/config"
export CONFIG_HOME="$XDG_CONFIG_HOME"
export CONFIG_DIR="$ROOT/config"
export PROJECT_ROOT="$ROOT"
mkdir -p "$HOME" "$XDG_CONFIG_HOME"

ui_heading() { :; }
ui_step() { :; }
ui_success() { :; }
ui_info() { :; }
ui_warn() { :; }
ui_error() { printf 'ERROR %s\n' "$*" >&2; }
ui_kv() { :; }
ui_divider() { :; }
ask_yes_no() { return 0; }

source "$ROOT/utils/common"
source "$ROOT/utils/symlinks"

# Portable defaults must not contain personal identity, credentials, signing
# identity, or host-specific SSH configuration.
git config --file "$ROOT/config/git/config" --list >/dev/null
if grep -Eq '/home/|/data/data/|/Users/|^\[projects\.|trusted_hash' "$ROOT/config/codex/config.toml"; then
    printf 'FAIL tracked Codex config contains machine-specific project trust state\\n' >&2
    exit 1
fi
if git config --file "$ROOT/config/git/config" --get-regexp '^(user|credential|gpg|github)\.' >/dev/null 2>&1; then
    printf 'FAIL tracked Git config contains personal or machine-specific settings\n' >&2
    exit 1
fi

git check-ignore -q config/git/config.local || {
    printf 'FAIL config.local is not ignored by Git\n' >&2
    exit 1
}
git check-ignore -q config/gh/hosts.yml || {
    printf 'FAIL GitHub CLI authentication state is not ignored\n' >&2
    exit 1
}
git check-ignore -q config/gh/state.yml || {
    printf 'FAIL GitHub CLI state is not ignored\n' >&2
    exit 1
}

# Migrate an existing global config without losing identity or credentials.
cat > "$HOME/.gitconfig" <<'EOF'
[user]
    name = Local Test User
    email = local@example.invalid
[credential]
    helper = store
[core]
    sshCommand = ssh -i /machine/private/key
EOF

link_git

local_config="$XDG_CONFIG_HOME/git/config.local"
[[ -f "$local_config" ]] || {
    printf 'FAIL personal Git config was not migrated\n' >&2
    exit 1
}
[[ ! -e "$HOME/.gitconfig" ]] || {
    printf 'FAIL legacy global Git config was not migrated\n' >&2
    exit 1
}
[[ "$(git config --file "$local_config" --get user.name)" == "Local Test User" ]]
[[ "$(git config --file "$local_config" --get user.email)" == "local@example.invalid" ]]
[[ "$(git config --file "$local_config" --get credential.helper)" == "store" ]]
[[ "$(git config --file "$local_config" --get core.sshCommand)" == "ssh -i /machine/private/key" ]]

# Git resolves relative includes against the linked config source path.
# The ignored companion symlink bridges that path to the XDG-local file.
[[ -L "$ROOT/config/git/config.local" ]]
[[ "$(readlink -- "$ROOT/config/git/config.local")" == "$local_config" ]]
[[ "$(git config --global --get user.name)" == "Local Test User" ]]
[[ "$(git config --global --get user.email)" == "local@example.invalid" ]]
[[ "$(git config --global --get color.branch.current)" == "bold #D7E9C3" ]]

# Re-running the linker must preserve the user's local file byte-for-byte.
before="$(cksum "$local_config" | awk '{print $1}')"
link_git
after="$(cksum "$local_config" | awk '{print $1}')"
[[ "$before" == "$after" ]] || {
    printf 'FAIL repeated linking modified personal Git config\n' >&2
    exit 1
}

# A pre-existing local file and legacy ~/.gitconfig must both survive.
rm -rf "$XDG_CONFIG_HOME/git"
mkdir -p "$XDG_CONFIG_HOME/git"
cat > "$XDG_CONFIG_HOME/git/config.local" <<'EOF'
[user]
    name = Existing XDG User
EOF
cat > "$HOME/.gitconfig" <<'EOF'
[user]
    email = existing-home@example.invalid
EOF
link_git
[[ "$(git config --file "$XDG_CONFIG_HOME/git/config.local" --get user.name)" == "Existing XDG User" ]]
[[ "$(git config --file "$HOME/.gitconfig" --get user.email)" == "existing-home@example.invalid" ]]

printf 'PASS portable Git config, private identity migration, and GitHub CLI state exclusions\n'
