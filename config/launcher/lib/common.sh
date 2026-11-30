#!/usr/bin/env bash
set -euo pipefail

LAUNCHER_HOME="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

launcher_die() {
    printf 'launcher: %s\n' "$*" >&2
    exit 1
}

launcher_require() {
    local dependency
    for dependency in "$@"; do
        command -v "$dependency" >/dev/null 2>&1 || launcher_die "required command not found: $dependency"
    done
}

launcher_runtime_dir() {
    [[ -n "${XDG_RUNTIME_DIR:-}" ]] || launcher_die "XDG_RUNTIME_DIR is not set; start from a graphical user session"
    [[ -d "$XDG_RUNTIME_DIR" && -w "$XDG_RUNTIME_DIR" ]] || launcher_die "XDG_RUNTIME_DIR is not writable"
    local runtime_dir="$XDG_RUNTIME_DIR/launcher"
    (umask 077; mkdir -p -- "$runtime_dir")
    [[ -O "$runtime_dir" ]] || launcher_die "runtime directory is not owned by this user"
    chmod 700 -- "$runtime_dir"
    printf '%s\n' "$runtime_dir"
}

launcher_kitty_ready() {
    local socket="$1"
    [[ -S "$socket" ]] && kitten @ --to="unix:$socket" ls >/dev/null 2>&1
}

launcher_kitty_has_tab() {
    local socket="$1" title="$2"
    kitten @ --to="unix:$socket" ls |
        jq -e --arg title "$title" 'any(.[]?.tabs[]?; .title == $title)' >/dev/null
}

launcher_wait_for_kitty() {
    local socket="$1" pid="$2" attempt
    for ((attempt=0; attempt<80; attempt++)); do
        launcher_kitty_ready "$socket" && return 0
        kill -0 "$pid" 2>/dev/null || return 1
        sleep 0.1
    done
    return 1
}
