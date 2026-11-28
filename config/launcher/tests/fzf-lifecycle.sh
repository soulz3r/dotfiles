#!/usr/bin/env bash
set -euo pipefail

TEST_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LAUNCHER_HOME="$(cd -- "$TEST_DIR/.." && pwd)"
temporary_dir="$(mktemp -d)"
trap 'rm -rf -- "$temporary_dir"' EXIT

mock_bin="$temporary_dir/bin"
data_home="$temporary_dir/data"
runtime_home="$temporary_dir/runtime"
mkdir -p "$mock_bin" "$data_home/applications" "$runtime_home"

cat >"$data_home/applications/test.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Test Application
Exec=not-used
DESKTOP

cat >"$mock_bin/fzf" <<'MOCK'
#!/usr/bin/env bash
cat >/dev/null
count_file="$FZF_TEST_COUNT"
count=0
[[ ! -f "$count_file" ]] || read -r count <"$count_file"
count=$((count + 1))
printf '%s\n' "$count" >"$count_file"
if ((count == 1)); then
    exit "$FZF_TEST_FIRST_STATUS"
fi
exit 42
MOCK

cat >"$mock_bin/gtk-launch" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK
cat >"$mock_bin/kitty" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK
cat >"$mock_bin/kitten" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK
chmod +x "$mock_bin/"*

run_case() {
    local first_status="$1"
    local case_dir="$temporary_dir/case-$first_status"
    local status=0
    mkdir -p "$case_dir"

    PATH="$mock_bin:$PATH" \
    HOME="$temporary_dir" \
    XDG_RUNTIME_DIR="$runtime_home" \
    XDG_DATA_HOME="$data_home" \
    XDG_DATA_DIRS="$temporary_dir/empty" \
    XDG_CURRENT_DESKTOP=Hyprland \
    XDG_STATE_HOME="$case_dir/state" \
    FZF_TEST_COUNT="$case_dir/count" \
    FZF_TEST_FIRST_STATUS="$first_status" \
        bash "$LAUNCHER_HOME/bin/launcher" >/dev/null 2>&1 || status=$?

    [[ "$status" -eq 42 ]] || {
        printf 'Expected fzf error 42 after normal exit %s, got %s\n' "$first_status" "$status" >&2
        return 1
    }

    local count
    read -r count <"$case_dir/count"
    [[ "$count" -eq 2 ]] || {
        printf 'Expected fzf to run twice after status %s, ran %s times\n' "$first_status" "$count" >&2
        return 1
    }
}

run_case 1
run_case 130
printf 'PASS fzf no-match and cancellation keep the launcher alive\n'
