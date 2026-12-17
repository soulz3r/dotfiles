#!/usr/bin/env bash
set -euo pipefail
trap 'status=$?; printf "FAIL git-config test at line %s: %s (exit %s)\n" "$LINENO" "$BASH_COMMAND" "$status" >&2; exit "$status"' ERR

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
TEST_ROOT="$(mktemp -d)"
trap 'rm -rf -- "$TEST_ROOT"' EXIT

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
[[ -L "$HOME/.gitconfig" ]] || {
    printf 'FAIL migrated Git config was not exposed through ~/.gitconfig\n' >&2
    exit 1
}
[[ "$(git config --file "$local_config" --get user.name)" == "Local Test User" ]]
[[ "$(git config --file "$local_config" --get user.email)" == "local@example.invalid" ]]
[[ "$(git config --file "$local_config" --get credential.helper)" == "store" ]]
[[ "$(git config --file "$local_config" --get core.sshCommand)" == "ssh -i /machine/private/key" ]]

# Git reads the XDG config, which includes config.local, for global settings.
[[ -L "$HOME/.gitconfig" ]]
[[ "$(readlink -- "$HOME/.gitconfig")" == "$XDG_CONFIG_HOME/git/config" ]]
[[ "$(git config --global --get user.name)" == "Local Test User" ]]
[[ "$(git config --global --get user.email)" == "local@example.invalid" ]]
color_branch="$(git config --global --get color.branch.current 2>/dev/null || true)"
if [[ "$color_branch" != "bold #D7E9C3" ]]; then
	printf 'FAIL expected global color.branch.current, got: %s\n' "${color_branch:-<unset>}" >&2
	git config --global --list --show-origin >&2 || true
	exit 1
fi

# Re-running the linker must preserve the user's local file byte-for-byte.
before="$(cksum "$local_config" | awk '{print $1}')"
link_git
after="$(cksum "$local_config" | awk '{print $1}')"
[[ "$before" == "$after" ]] || {
    printf 'FAIL repeated linking modified personal Git config\n' >&2
    exit 1
}

# A pre-existing local file and independent legacy ~/.gitconfig must both survive.
rm -f "$HOME/.gitconfig"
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
[[ "$(git config --global --get user.name)" == "Existing XDG User" ]]

printf 'PASS portable Git config, private identity migration, and GitHub CLI state exclusions\n'
