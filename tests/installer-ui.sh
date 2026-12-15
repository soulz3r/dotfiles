#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
state="$tmp/state"
plain="$(NO_COLOR=1 TERM=dumb bash -c 'source "$1/utils/ui"; ui_init; ui_begin freebsd; ui_banner; ui_heading Plan; ui_kv Platform FreeBSD; ui_step Checking; ui_success Done' _ "$ROOT" 2>&1)"
[[ "$plain" == *"Plan"* && "$plain" == *"Platform"* && "$plain" == *"Done"* ]] || { echo "FAIL plain UI output" >&2; exit 1; }
[[ "$plain" != *$'\033'* ]] || { echo "FAIL plain output contains ANSI escapes" >&2; exit 1; }
echo "PASS line-oriented UI and NO_COLOR"
progress="$(bash -c 'source "$1/utils/ui"; ui_init; ui_begin freebsd; INSTALL_COMMAND=full; INSTALL_PROFILE=desktop; ui_stage_plan Packages Configurations Neovim; ui_stage 1 3 Packages; ui_stage_result 1 done' _ "$ROOT" 2>&1)"
grep -Fq '[1/3] Packages' <<<"$progress"
grep -Eq 'Configurations[[:space:]]+(-|–)' <<<"$progress"
grep -Fq 'Packages completed' <<<"$progress"
[[ "$progress" != *mkdir -p "$state"
status=0
TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" full >"$tmp/no-yes.out" 2>&1 || status=$?
[[ "$status" -eq 2 ]] || { echo "FAIL noninteractive mutation must exit 2 without --yes" >&2; exit 1; }
grep -Fq 'Non-interactive mode requires --yes' "$tmp/no-yes.out"
grep -Fq 'Plan' "$tmp/no-yes.out"
echo "PASS noninteractive confirmation gate"
TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" full --dry-run >"$tmp/dry-run.out" 2>&1
grep -Fq 'Dry run complete' "$tmp/dry-run.out"
grep -Fq 'Full log:' "$tmp/dry-run.out"
echo "PASS dry-run and persistent XDG log"
for command in packages link repair; do
	TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" "$command" --dry-run >"$tmp/$command.out" 2>&1
	grep -Fq 'Dry run complete' "$tmp/$command.out" || { echo "FAIL $command dry-run" >&2; exit 1; }
done
TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" full --dry-run --quiet >"$tmp/quiet.out" 2>&1
! grep -Fq 'Plan' "$tmp/quiet.out" || { echo "FAIL quiet mode printed plan" >&2; exit 1; }
grep -Fq 'Results' "$tmp/quiet.out"
TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" full --dry-run --verbose >"$tmp/verbose.out" 2>&1
grep -Fq 'Plan' "$tmp/verbose.out"
echo "PASS independent command dry-runs and quiet/verbose modes"
bash "$ROOT/install" --help >"$tmp/help.out"
for option in full packages link repair status --dry-run --yes --force --ask --verbose --quiet --profile; do
	grep -Fq -- "$option" "$tmp/help.out" || { echo "FAIL help missing $option" >&2; exit 1; }
done
echo "PASS documented CLI help"
ROOT="$ROOT" XDG_STATE_HOME="$state" python3 - <<'PY'
import errno, fcntl, os, pty, select, signal, struct, subprocess, termios, time
root=os.environ["ROOT"]
def run_pty(keys, expected, env_extra=None, interrupt=False, columns=80):
    master, slave=pty.openpty()
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, columns, 0, 0))
    env=os.environ.copy()
    env.update({"TERM":"xterm-256color","XDG_STATE_HOME":os.environ["XDG_STATE_HOME"]})
    env.update(env_extra or {})
    def attach():
        os.setsid()
        fcntl.ioctl(0, termios.TIOCSCTTY, 0)
    p=subprocess.Popen(["bash","install"],cwd=root,stdin=slave,stdout=slave,stderr=slave,env=env,preexec_fn=attach,close_fds=True)
    os.close(slave)
    data=b""
    try:
        time.sleep(.2)
        if interrupt:
            os.kill(p.pid, signal.SIGINT)
        else:
            os.write(master, keys)
        deadline=time.monotonic()+5
        while time.monotonic()<deadline and p.poll() is None:
            ready,_,_=select.select([master],[],[],.1)
            if ready:
                try: data+=os.read(master,65536)
                except OSError as e:
                    if e.errno==errno.EIO: break
                    raise
        if p.poll() is None:
            p.kill(); raise AssertionError("installer did not exit")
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
    assert "\x1b[?1049h" not in out and "\x1b[?25l" not in out, "UI must not use alternate screen or hide cursor"
    assert "\x1b" not in out, "line-oriented menu should not emit terminal control sequences"
    if interrupt: assert status==130, f"Ctrl-C returned {status}"
    return out
menu=run_pty(b"q\n","What do you want to do?")
assert "1  Full setup" in menu and "6  Advanced" in menu
print("PASS numbered menu and quit")
narrow=run_pty(b"q\\n","What do you want to do?",columns=60)
assert "1  Full setup" in narrow
print("PASS narrow terminal menu")
advanced=run_pty(b"6\nb\nq\n","Advanced")
assert "Dry-run / show plan only" in advanced
print("PASS Advanced menu back-navigation")
dry=run_pty(b"6\n1\n","Dry run complete", {"TERMUX_VERSION":"ci","PREFIX":"/tmp"})
assert "Full log:" in dry
print("PASS menu dry-run path")
run_pty(b"","Interrupted by INT",interrupt=True)
print("PASS Ctrl-C without terminal mode changes")
PY
echo "PASS installer interface regression tests"
\\033'* ]] || { echo "FAIL progress emitted terminal control sequences" >&2; exit 1; }
echo "PASS hierarchical progress output"
state_machine="$(bash -c 'source "$1/utils/ui"; ui_transition ADVANCED; ui_transition MENU; ui_transition PLAN; ui_transition CONFIRM; ui_transition RUNNING; ui_transition FAILED; ui_transition RUNNING; ui_transition SUMMARY; if ui_transition RUNNING; then exit 1; fi; printf "%s" "$UI_MODE"' _ "$ROOT" 2>/dev/null)"
[[ "$state_machine" == SUMMARY ]] || { echo "FAIL invalid UI state transition was accepted" >&2; exit 1; }
echo "PASS explicit UI state transitions"
mkdir -p "$state"
status=0
TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" full >"$tmp/no-yes.out" 2>&1 || status=$?
[[ "$status" -eq 2 ]] || { echo "FAIL noninteractive mutation must exit 2 without --yes" >&2; exit 1; }
grep -Fq 'Non-interactive mode requires --yes' "$tmp/no-yes.out"
grep -Fq 'Plan' "$tmp/no-yes.out"
echo "PASS noninteractive confirmation gate"
TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" full --dry-run >"$tmp/dry-run.out" 2>&1
grep -Fq 'Dry run complete' "$tmp/dry-run.out"
grep -Fq 'Full log:' "$tmp/dry-run.out"
echo "PASS dry-run and persistent XDG log"
for command in packages link repair; do
	TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" "$command" --dry-run >"$tmp/$command.out" 2>&1
	grep -Fq 'Dry run complete' "$tmp/$command.out" || { echo "FAIL $command dry-run" >&2; exit 1; }
done
TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" full --dry-run --quiet >"$tmp/quiet.out" 2>&1
! grep -Fq 'Plan' "$tmp/quiet.out" || { echo "FAIL quiet mode printed plan" >&2; exit 1; }
grep -Fq 'Results' "$tmp/quiet.out"
TERM=dumb TERMUX_VERSION=ci PREFIX=/tmp XDG_STATE_HOME="$state" bash "$ROOT/install" full --dry-run --verbose >"$tmp/verbose.out" 2>&1
grep -Fq 'Plan' "$tmp/verbose.out"
echo "PASS independent command dry-runs and quiet/verbose modes"
bash "$ROOT/install" --help >"$tmp/help.out"
for option in full packages link repair status --dry-run --yes --force --ask --verbose --quiet --profile; do
	grep -Fq -- "$option" "$tmp/help.out" || { echo "FAIL help missing $option" >&2; exit 1; }
done
echo "PASS documented CLI help"
ROOT="$ROOT" XDG_STATE_HOME="$state" python3 - <<'PY'
import errno, fcntl, os, pty, select, signal, struct, subprocess, termios, time
root=os.environ["ROOT"]
def run_pty(keys, expected, env_extra=None, interrupt=False, columns=80):
    master, slave=pty.openpty()
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, columns, 0, 0))
    env=os.environ.copy()
    env.update({"TERM":"xterm-256color","XDG_STATE_HOME":os.environ["XDG_STATE_HOME"]})
    env.update(env_extra or {})
    def attach():
        os.setsid()
        fcntl.ioctl(0, termios.TIOCSCTTY, 0)
    p=subprocess.Popen(["bash","install"],cwd=root,stdin=slave,stdout=slave,stderr=slave,env=env,preexec_fn=attach,close_fds=True)
    os.close(slave)
    data=b""
    try:
        time.sleep(.2)
        if interrupt:
            os.kill(p.pid, signal.SIGINT)
        else:
            os.write(master, keys)
        deadline=time.monotonic()+5
        while time.monotonic()<deadline and p.poll() is None:
            ready,_,_=select.select([master],[],[],.1)
            if ready:
                try: data+=os.read(master,65536)
                except OSError as e:
                    if e.errno==errno.EIO: break
                    raise
        if p.poll() is None:
            p.kill(); raise AssertionError("installer did not exit")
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
    assert "\x1b[?1049h" not in out and "\x1b[?25l" not in out, "UI must not use alternate screen or hide cursor"
    assert "\x1b" not in out, "line-oriented menu should not emit terminal control sequences"
    if interrupt: assert status==130, f"Ctrl-C returned {status}"
    return out
menu=run_pty(b"q\n","What do you want to do?")
assert "1  Full setup" in menu and "6  Advanced" in menu
print("PASS numbered menu and quit")
narrow=run_pty(b"q\\n","What do you want to do?",columns=60)
assert "1  Full setup" in narrow
print("PASS narrow terminal menu")
advanced=run_pty(b"6\nb\nq\n","Advanced")
assert "Dry-run / show plan only" in advanced
print("PASS Advanced menu back-navigation")
dry=run_pty(b"6\n1\n","Dry run complete", {"TERMUX_VERSION":"ci","PREFIX":"/tmp"})
assert "Full log:" in dry
print("PASS menu dry-run path")
run_pty(b"","Interrupted by INT",interrupt=True)
print("PASS Ctrl-C without terminal mode changes")
PY
echo "PASS installer interface regression tests"
