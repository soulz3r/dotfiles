#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
command -v zsh >/dev/null 2>&1 || {
    printf 'SKIP Zsh plugin startup test (zsh is not installed)\n'
    exit 0
}

TEST_ROOT="$(mktemp -d)"
trap 'rm -rf -- "$TEST_ROOT"' EXIT
mkdir -p "$TEST_ROOT/bin" "$TEST_ROOT/zdotdir"
export ZDOTDIR="$TEST_ROOT/zdotdir"
export XDG_DATA_HOME="$TEST_ROOT/data"
export GIT_LOG="$TEST_ROOT/git.log"
export PATH="$TEST_ROOT/bin:$PATH"

cat > "$TEST_ROOT/bin/git" <<'MOCK_GIT'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$GIT_LOG"
if [[ "$1" == clone ]]; then
    destination="${@: -1}"
    mkdir -p "$destination/.git"
    case "$3" in
        *zsh-history-substring-search*)
            : > "$destination/zsh-history-substring-search.zsh"
            ;;
        *zsh-syntax-highlighting*)
            : > "$destination/zsh-syntax-highlighting.zsh"
            ;;
    esac
fi
MOCK_GIT
chmod +x "$TEST_ROOT/bin/git"

zsh -fc '
    source "$1"
    (( $+functions[zplugin-install] )) || exit 1
    [[ ! -s "$GIT_LOG" ]] || {
        print -u2 "FAIL plugin startup invoked Git"
        exit 1
    }
    zplugin-install || exit 1
' zsh "$ROOT/config/zsh/plugins.zsh"

grep -Fq 'clone --depth=1 https://github.com/zsh-users/zsh-history-substring-search.git' "$GIT_LOG" || {
    printf 'FAIL explicit plugin installation did not clone history search\n' >&2
    exit 1
}

printf 'PASS Zsh startup is offline; plugin installation is explicit\n'
