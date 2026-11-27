#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
temporary_dir="$(mktemp -d)"
trap 'rm -rf -- "$temporary_dir"' EXIT

mock_bin="$temporary_dir/bin"
data_home="$temporary_dir/data"
runtime_dir="$temporary_dir/runtime"
mkdir -p "$mock_bin" "$data_home/applications" "$runtime_dir/launcher"

cat >"$data_home/applications/sample.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Sample Application
Exec=not-used
DESKTOP

cat >"$data_home/applications/nvim.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Neovim
Exec=nvim
DESKTOP

cat >"$mock_bin/fzf" <<'MOCK'
#!/usr/bin/env bash
cat >"$FZF_ENTRIES"
count=0
[[ ! -f "$FZF_COUNT" ]] || read -r count <"$FZF_COUNT"
count=$((count + 1))
printf '%s\n' "$count" >"$FZF_COUNT"
if ((count == 1)); then
    printf '__launcher_nvim__\n'
else
    exit 42
fi
MOCK

cat >"$mock_bin/setsid" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$LAUNCH_ACTIONS"
MOCK

cat >"$mock_bin/kitty" <<'MOCK'
#!/usr/bin/env bash
printf 'kitty %s\n' "$*" >>"$LAUNCH_ACTIONS"
MOCK

cat >"$mock_bin/gtk-launch" <<'MOCK'
#!/usr/bin/env bash
printf 'gtk-launch %s\n' "$*" >>"$LAUNCH_ACTIONS"
MOCK

cat >"$mock_bin/kitten" <<'MOCK'
#!/usr/bin/env bash
printf 'kitten %s\n' "$*" >>"$LAUNCH_ACTIONS"
MOCK

chmod +x "$mock_bin/"*

socket="$runtime_dir/launcher/session.sock"
python3 - "$socket" <<'PY'
import socket
import sys

sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
sock.bind(sys.argv[1])
sock.close()
PY

export PATH="$mock_bin:$PATH"
export HOME="$temporary_dir"
export XDG_RUNTIME_DIR="$runtime_dir"
export XDG_DATA_HOME="$data_home"
export XDG_DATA_DIRS="$temporary_dir/empty"
export XDG_STATE_HOME="$temporary_dir/state"
export XDG_CURRENT_DESKTOP=Hyprland
export FZF_COUNT="$temporary_dir/fzf-count"
export FZF_ENTRIES="$temporary_dir/fzf-entries"
export LAUNCH_ACTIONS="$temporary_dir/actions"
: >"$LAUNCH_ACTIONS"

status=0
bash "$LAUNCHER_HOME/bin/launcher" >/dev/null 2>&1 || status=$?
[[ "$status" -eq 42 ]] || {
    printf 'Expected launcher to reach the second fzf invocation, got status %s\n' "$status" >&2
    exit 1
}

[[ "$(grep -ci '^Neovim[[:space:]]' "$FZF_ENTRIES")" -eq 1 ]] || {
    printf 'Expected exactly one Neovim entry in the normal launcher.\n' >&2
    cat "$FZF_ENTRIES" >&2
    exit 1
}
grep -Fq $'Neovim\t__launcher_nvim__' "$FZF_ENTRIES" || {
    printf 'The remaining Neovim entry is not the Kitty launcher action.\n' >&2
    exit 1
}
grep -Fq -- 'kitty nvim' "$LAUNCH_ACTIONS" || {
    printf 'Neovim was not launched in a Kitty terminal.\n' >&2
    exit 1
}
grep -Fq -- 'resize-os-window --match env:LAUNCHER_SESSION=1 --action=hide' "$LAUNCH_ACTIONS" || {
    printf 'Launcher window was not hidden after launching Neovim.\n' >&2
    exit 1
}
! grep -Fq -- 'gtk-launch __launcher_nvim__' "$LAUNCH_ACTIONS"

printf 'PASS main Launcher shows one Neovim entry and opens it in a separate Kitty terminal\n'
