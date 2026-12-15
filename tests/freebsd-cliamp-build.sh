#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d)"
trap 'rm -rf -- "$TEST_ROOT"' EXIT

export PROJECT_ROOT="$ROOT"
export HOME="$TEST_ROOT/home"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_DATA_HOME="$HOME/.local/share"
mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME"

source "$ROOT/utils/common"
source "$ROOT/utils/installs"

PLATFORM=freebsd
install_cliamp_freebsd

binary="$HOME/.local/bin/cliamp"
[[ -x "$binary" ]] || {
    printf 'FAIL CLIAMP executable was not installed\n' >&2
    exit 1
}
command -v go >/dev/null 2>&1 || {
    printf 'FAIL Go is required to inspect the built CLIAMP binary\n' >&2
    exit 1
}
go version -m "$binary" | grep -Fq 'github.com/bjarneo/cliamp' || {
    printf 'FAIL installed executable does not contain CLIAMP Go build metadata\n' >&2
    exit 1
}
"$binary" --help >/dev/null

printf 'PASS FreeBSD CLIAMP source build and executable smoke test\n'
