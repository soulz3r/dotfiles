#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
state="$tmp/state"

plain="$(NO_COLOR=1 TERM=dumb bash -c 'source "$1/utils/ui"; ui_init; ui_begin freebsd; ui_banner; ui_heading Plan; ui_kv Platform FreeBSD; ui_step Checking; ui_success Done' _ "$ROOT" 2>&1)"
[[ "$plain" == *"Plan"* && "$plain" == *"Platform"* && "$plain" == *"Done"* ]]
[[ "$plain" != *$'\033'* ]]
echo "PASS plain output and NO_COLOR"

plan_snapshot="$(TERM=dumb LC_ALL=C COLUMNS=80 bash -c '
source "$1/utils/ui"
source "$1/lib/installer/report.sh"
ui_init
ui_begin termux
PLATFORM=termux INSTALL_PROFILE=terminal INSTALL_COMMAND=link
INSTALL_COMPONENT="" INSTALL_FORCE=0 INSTALL_ASK=0 INSTALL_VERBOSE=0 INSTALL_QUIET=0
INSTALL_DRY_RUN=1 INSTALL_YES=0 INSTALL_OPTIONAL=() INSTALL_RUN_LOG=""
TERMUX_DOTS=(one two)
ui_show_plan
' _ "$ROOT")"
expected_plan="$(printf '\nPlan\n  Platform  Termux    Profile  terminal\n------------------------------------------------------------\n\nActions\n  %-16s %s\n  %-16s %s\n  %-16s %s\n  * Configurations 2 managed targets (safe linking)\n  * Optional       none\n\nNotes\n  * Unmanaged files are preserved by default; --force backs them up and replaces them, while --ask requests one approval for the replacement batch.' 'Overwrite' 'Preserve unmanaged' 'Output' 'Normal' 'Execution' 'Dry run')"
[[ "$plan_snapshot" == "$expected_plan" ]] || { printf 'FAIL plan snapshot mismatch\\n--- actual ---\\n%s\\n' "$plan_snapshot" >&2; exit 1; }
echo "PASS plan output snapshot"

progress="$(bash -c 'source "$1/utils/ui"; ui_init; ui_begin freebsd; INSTALL_COMMAND=full; INSTALL_PROFILE=desktop; ui_stage_plan Packages Configurations Neovim; ui_stage 1 3 Packages; ui_stage_result 1 done' _ "$ROOT" 2>&1)"
grep -Fq '[1/3] Packages' <<<"$progress"
grep -Eq 'Configurations[[:space:]]+(-|–)' <<<"$progress"
grep -Fq 'Packages completed' <<<"$progress"
[[ "$progress" != *$'\033'* ]]
echo "PASS hierarchical progress output"

expected_progress="$(printf '\nFull setup\n  Platform  Termux    Profile  terminal\n------------------------------------------------------------\n\nExecution\n  [1/3] Packages  *\n  [2/3] Configurations  -\n  [3/3] Neovim  -\n  + Packages completed\n  * [2/3] Configurations\n  - Configurations skipped')"
progress_snapshot="$(TERM=dumb LC_ALL=C COLUMNS=80 bash -c '
source "$1/utils/ui"
ui_init
ui_begin termux
INSTALL_COMMAND=full INSTALL_PROFILE=terminal
ui_stage_plan Packages Configurations Neovim
ui_stage 1 3 Packages
ui_stage_result 1 done
ui_stage 2 3 Configurations
ui_stage_result 2 skipped
' _ "$ROOT")"
[[ "$progress_snapshot" == "$expected_progress" ]] || { printf 'FAIL progress snapshot mismatch\\n--- actual ---\\n%s\\n' "$progress_snapshot" >&2; exit 1; }
echo "PASS progress output snapshot"

state_machine="$(bash -c 'source "$1/utils/ui"; ui_transition ADVANCED; ui_transition MENU; ui_transition PLAN; ui_transition CONFIRM; ui_transition RUNNING; ui_transition FAILED; ui_transition RUNNING; ui_transition SUMMARY; if ui_transition RUNNING; then exit 1; fi; printf "%s" "$UI_MODE"' _ "$ROOT" 2>/dev/null)"
[[ "$state_machine" == SUMMARY ]]
echo "PASS explicit UI state transitions"

mkdir -p "$state"
status=0
TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" full >"$tmp/no-yes.out" 2>&1 || status=$?
[[ "$status" -eq 2 ]]
grep -Fq 'Non-interactive mode requires --yes' "$tmp/no-yes.out"
grep -Fq 'Plan' "$tmp/no-yes.out"
echo "PASS noninteractive confirmation gate"

yes_output="$(TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash -c '
ROOT="$1"
PROJECT_ROOT="$ROOT"
source "$ROOT/utils/common"
source "$ROOT/utils/ui"
source "$ROOT/utils/packages"
source "$ROOT/utils/installs"
source "$ROOT/utils/symlinks"
source "$ROOT/lib/installer/stages.sh"
source "$ROOT/lib/installer/report.sh"
source "$ROOT/lib/installer/diagnostics.sh"
source "$ROOT/lib/installer/commands.sh"
source "$ROOT/lib/installer/main.sh"
package_installed_count() { printf 0; }
termux_package_plan_counts() { printf "0 0 1"; }
installer_run_selected() { printf "MOCK_CORE_EXECUTED\\n"; return 0; }
installer_main full --yes
' _ "$ROOT")"
grep -Fq 'Plan' <<<"$yes_output"
grep -Fq 'MOCK_CORE_EXECUTED' <<<"$yes_output"
echo "PASS noninteractive --yes executes the shared core after printing its plan"

status_output="$(TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash -c '
ROOT="$1"
PROJECT_ROOT="$ROOT"
source "$ROOT/utils/common"
source "$ROOT/utils/ui"
source "$ROOT/utils/packages"
source "$ROOT/utils/installs"
source "$ROOT/utils/symlinks"
source "$ROOT/lib/installer/stages.sh"
source "$ROOT/lib/installer/report.sh"
source "$ROOT/lib/installer/diagnostics.sh"
source "$ROOT/lib/installer/commands.sh"
source "$ROOT/lib/installer/main.sh"
installer_run_selected() { printf "MOCK_STATUS_EXECUTED\\n"; return 0; }
installer_main status
' _ "$ROOT")"
grep -Fq 'MOCK_STATUS_EXECUTED' <<<"$status_output"
grep -Fq 'Status finished in' <<<"$status_output"
echo "PASS noninteractive read-only status command"

logs_before=0
[[ -d "$state/dotfiles/logs" ]] && logs_before="$(find "$state/dotfiles/logs" -type f | wc -l | tr -d ' ')"
TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" full --dry-run >"$tmp/dry-run.out" 2>&1
grep -Fq 'Dry run complete' "$tmp/dry-run.out"
grep -Fq 'No log written (dry run).' "$tmp/dry-run.out"
logs_after=0
[[ -d "$state/dotfiles/logs" ]] && logs_after="$(find "$state/dotfiles/logs" -type f | wc -l | tr -d ' ')"
[[ "$logs_after" == "$logs_before" ]] || { echo "FAIL dry-run created a persistent log"; exit 1; }
echo "PASS dry-run is read-only and does not create a log"

for command in packages link repair; do
	TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" "$command" --dry-run >"$tmp/$command.out" 2>&1
	grep -Fq 'Dry run complete' "$tmp/$command.out"
done
TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" full --dry-run --quiet >"$tmp/quiet.out" 2>&1
! grep -Fq 'Plan' "$tmp/quiet.out"
grep -Fq 'Results' "$tmp/quiet.out"
TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" full --dry-run --verbose >"$tmp/verbose.out" 2>&1
grep -Fq 'Plan' "$tmp/verbose.out"
echo "PASS independent command dry-runs and quiet/verbose modes"

summary_snapshot="$(TERM=dumb LC_ALL=C COLUMNS=80 bash -c '
source "$1/utils/ui"
source "$1/lib/installer/report.sh"
ui_init
ui_begin termux
PLATFORM=termux INSTALL_COMMAND=link INSTALL_PROFILE=terminal
INSTALL_STARTED=$SECONDS INSTALL_CANCELLED=0 INSTALL_DRY_RUN=0
INSTALL_LINKED_COUNT=2 INSTALL_ALREADY_LINKED_COUNT=1 INSTALL_LINK_SKIPPED_COUNT=0
INSTALL_COMPLETED=("Configurations") INSTALL_FAILED=() INSTALL_SKIPPED=()
INSTALL_RUN_LOG="$2/install.log" INSTALL_NEXT_STEPS=()
HOME="$2/home" PATH=/usr/bin
ui_summary 0
' _ "$ROOT" "$tmp" | sed "s|$tmp/install.log|<LOG>|")"
for expected in \
	"Completed" \
	"Platform  Termux" \
	"Configurations finished in 0s" \
	"Results" \
	"2 linked, 1 already linked, 0 preserved" \
	"1 stage(s) completed" \
	"Completed successfully." \
	"Log saved to: <LOG>"; do
	[[ "$summary_snapshot" == *"$expected"* ]] || {
		printf 'FAIL summary output is missing: %s\\n--- actual ---\\n%s\\n' "$expected" "$summary_snapshot" >&2
		exit 1
	}
done
echo "PASS summary output snapshot"

bash "$ROOT/install" --help >"$tmp/help.out"
for option in full packages link repair status --dry-run --yes --force --ask --verbose --quiet --profile; do
	grep -Fq -- "$option" "$tmp/help.out"
done
echo "PASS documented CLI help"

ROOT="$ROOT" XDG_STATE_HOME="$state" python3 - <<'PY'
import errno, fcntl, os, pty, select, signal, struct, subprocess, termios, time
root=os.environ["ROOT"]
def run_pty(keys, expected, env_extra=None, interrupt=False, columns=80, command=None, expected_status=None):
    master, slave=pty.openpty()
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, columns, 0, 0))
    env=os.environ.copy()
    env.update({"TERM":"xterm-256color","XDG_STATE_HOME":os.environ["XDG_STATE_HOME"],"ROOT":root,"TERMUX_VERSION":"ci","PREFIX":"/tmp"})
    env.update(env_extra or {})
    def attach():
        os.setsid()
        fcntl.ioctl(0, termios.TIOCSCTTY, 0)
    argv=["bash","install"] if command is None else ["bash","-c",command]
    p=subprocess.Popen(argv,cwd=root,stdin=slave,stdout=slave,stderr=slave,env=env,preexec_fn=attach,close_fds=True)
    os.close(slave)
    data=b""
    try:
        time.sleep(.2)
        if interrupt:
            os.kill(p.pid, signal.SIGINT)
        else:
            os.write(master, keys)
        deadline=time.monotonic()+4
        while time.monotonic()<deadline and p.poll() is None:
            ready,_,_=select.select([master],[],[],.1)
            if ready:
                try: data+=os.read(master,65536)
                except OSError as e:
                    if e.errno==errno.EIO: break
                    raise
        if p.poll() is None:
            try: os.killpg(p.pid, signal.SIGKILL)
            except ProcessLookupError: pass
            p.wait()
            tail=data.decode(errors="replace")[-1200:]
            raise AssertionError(f"PTY child timed out waiting for {expected!r}; output tail:\\n{tail}")
        status=p.wait()
        while True:
            ready,_,_=select.select([master],[],[],.05)
            if not ready: break
            try: data+=os.read(master,65536)
            except OSError as e:
                if e.errno==errno.EIO: break
                raise
    finally:
        os.close(master)
    out=data.decode(errors="replace")
    assert expected in out, f"missing expected output {expected!r}: {out[-1000:]}"
    assert "\x1b[?1049h" not in out and "\x1b[?25l" not in out
    assert "\x1b" not in out, "line-oriented UI emitted terminal control sequences"
    if interrupt: assert status==130, f"Ctrl-C returned {status}"
    if expected_status is not None: assert status==expected_status, f"command returned {status}, expected {expected_status}"
    return out

menu=run_pty(b"q\n","What do you want to do?")
assert "1  Full setup" in menu and "6  Advanced" in menu
print("PASS numbered menu and quit", flush=True)

blank_menu=run_pty(b"\nq\n","Choose a numbered action")
assert "1  Full setup" in blank_menu
print("PASS Enter does not silently select Full setup", flush=True)

dumb_menu=run_pty(b"q\n","What do you want to do?", {"TERM":"dumb"})
assert "1  Full setup" in dumb_menu
print("PASS TERM=dumb keeps the plain-text menu interactive", flush=True)

menu_script = r'''
source "$ROOT/utils/ui"
ui_init
ui_begin termux
ui_menu
printf "RESULT=%s\\n" "$UI_MENU_RESULT"
'''
for key, result in [(b"1\n","all"),(b"2\n","packages"),(b"3\n","link"),(b"4\n","repair"),(b"5\n","check")]:
    run_pty(key, "RESULT=" + result, command=menu_script)
print("PASS every top-level menu action maps to its CLI command", flush=True)

narrow=run_pty(b"q\n","What do you want to do?",columns=60)
assert "1  Full setup" in narrow
print("PASS narrow terminal menu", flush=True)

advanced=run_pty(b"6\nb\nq\n","Advanced settings")
assert "Dry run" in advanced and "c  Continue" in advanced
print("PASS Advanced menu back-navigation", flush=True)

compositor_script = r'''
source "$ROOT/utils/ui"
ui_init
ui_begin arch
INSTALL_PROFILE=desktop
INSTALL_COMPOSITOR=hyprland
ui_menu
printf "RESULT=%s COMPOSITOR=%s\\n" "$UI_MENU_RESULT" "$UI_MENU_COMPOSITOR"
'''
compositor=run_pty(b"6\n7\n1\nc\n","RESULT=advanced-run COMPOSITOR=i3",command=compositor_script)
print("PASS Arch compositor is configurable and waits for Continue", flush=True)

termux_options=run_pty(b"6\nq\n","Advanced settings")
assert "CLIAMP" not in termux_options and "yt-dlp" not in termux_options
assert "Choose compositor" not in termux_options
assert "3 desktop" not in termux_options
print("PASS Advanced choices are filtered for Termux", flush=True)

invalid_advanced=run_pty(b"6\nx\nb\nq\n","Invalid choice")
print("PASS invalid Advanced choices are explained", flush=True)

verbose_menu_script = r'''
source "$ROOT/utils/ui"
ui_init
ui_begin termux
INSTALL_PROFILE=terminal
ui_menu
printf "RESULT=%s VERBOSE=%s\\n" "$UI_MENU_RESULT" "$UI_MENU_VERBOSE"
'''
verbose_menu=run_pty(b"6\n3\nc\n","RESULT=advanced-run VERBOSE=1",command=verbose_menu_script)
assert "Verbose logging  off" in verbose_menu
assert "Verbose logging  on" in verbose_menu
print("PASS Advanced verbose setting is retained until Continue", flush=True)

combined=run_pty(b"6\n3\n4\n5\n1\nb\n6\n2\nc\n","Dry run complete", {"TERMUX_VERSION":"ci","PREFIX":"/tmp"})
assert "Output" in combined and "Verbose" in combined
assert "Dry run" in combined
assert "editors component only" in combined
assert "--deja" in combined
assert "Cancelled" not in combined
print("PASS multiple Advanced settings combine and dry-run without executing installation", flush=True)

blank_confirmation=run_pty(b"1\n\n","Cancelled", {"TERMUX_VERSION":"ci","PREFIX":"/tmp"})
assert "[y/N]" in blank_confirmation
assert "MOCK_CORE_EXECUTED" not in blank_confirmation
print("PASS empty confirmation safely defaults to No", flush=True)

verbose_declined=run_pty(b"6\n3\nc\nn\n","Proceed with full", {"TERMUX_VERSION":"ci","PREFIX":"/tmp"})
assert any(line.strip().startswith("Output") and "Verbose" in line for line in verbose_declined.splitlines())
assert "Cancelled" in verbose_declined
assert "MOCK_CORE_EXECUTED" not in verbose_declined
print("PASS Advanced settings still require explicit confirmation", flush=True)

substeps_script = r'''
source "$ROOT/utils/ui"
ui_init
ui_begin termux
INSTALL_COMMAND=full
INSTALL_PROFILE=terminal
ui_step "Official repositories"
ui_substep "AUR" running
ui_substep "Managed tools" already
'''
substeps=run_pty(b"","Official repositories",command=substeps_script)
assert "Official repositories" in substeps
assert "AUR" in substeps
assert "Managed tools already installed" in substeps
assert "→" not in substeps, "running substeps must use the specified status glyphs only"
print("PASS concise interactive substep status", flush=True)

escaped=run_pty(b"6\n\x1b\nq\n","What do you want to do?")
assert "Advanced" in escaped
print("PASS Escape back-navigation", flush=True)

quit_advanced=run_pty(b"6\nq\n","Cancelled")
print("PASS q quits from Advanced", flush=True)

dry=run_pty(b"6\n4\nc\n","Dry run complete", {"TERMUX_VERSION":"ci","PREFIX":"/tmp"})
assert "No log written (dry run)." in dry
print("PASS menu dry-run path", flush=True)

declined=run_pty(b"1\nn\n","Proceed with full", {"TERMUX_VERSION":"ci","PREFIX":"/tmp"})
assert "Cancelled" in declined
assert "Invalid installer UI transition" not in declined
print("PASS plan-to-confirm transition and safe cancellation", flush=True)

recovery_script = r'''
source "$ROOT/utils/ui"
source "$ROOT/lib/installer/stages.sh"
ui_init
ui_begin termux
INSTALL_COMMAND=full
INSTALL_PROFILE=terminal
INSTALL_RUN_LOG="$XDG_STATE_HOME/recovery.log"
: >"$INSTALL_RUN_LOG"
INSTALL_STAGE_INDEX=0
INSTALL_STAGE_TOTAL=1
INSTALL_COMPLETED=()
INSTALL_FAILED=()
INSTALL_SKIPPED=()
ui_stage_plan "Injected stage"
attempt=0
flaky() {
    attempt=$((attempt+1))
    if ((attempt==1)); then printf "injected failure\n" >&2; return 1; fi
    return 0
}
run_stage "Injected stage" flaky
result=$?
printf "attempts=%s\\n" "$attempt"
exit "$result"
'''
retried=run_pty(b"1\n","Injected stage completed",command=recovery_script)
assert "The following item failed:" in retried
assert "Injected stage (exit status 1)" in retried
assert "Retry failed steps" in retried
assert "Full log" in retried
print("PASS failure recovery retry", flush=True)
skipped=run_pty(b"2\n","Injected stage skipped",command=recovery_script)
print("PASS failure recovery skip", flush=True)
shown=run_pty(b"3\n5\n","injected failure",{"LESS":"-F -X"},command=recovery_script,expected_status=1)
assert "attempts=1" in shown
print("PASS failure recovery show-log and abort", flush=True)
paged=run_pty(b"4\n5\n","injected failure",{"PAGER":"cat"},command=recovery_script,expected_status=1)
assert "attempts=1" in paged
print("PASS failure recovery pager and abort", flush=True)
run_pty(b"","Interrupted by INT",interrupt=True)
print("PASS Ctrl-C without terminal mode changes", flush=True)
PY
echo "PASS installer interface regression tests"
