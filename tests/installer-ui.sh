#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/utils/ui"
NO_COLOR=1
export NO_COLOR
ui_init
output="$({ ui_banner; ui_heading "Environment diagnostics"; ui_kv "Platform" "FreeBSD"; ui_stage 1 2 "Package installation"; ui_step "Checking package catalogue"; ui_success "Package installation completed"; ui_warn "Example recoverable warning"; ui_error "Example test error"; } 2>&1)"
for expected in "MINMAX  /  DOTFILES" "Environment diagnostics" "Platform" "Package installation" "Checking package catalogue" "completed" "warning" "error"; do
	printf '%s\n' "$output" | grep -Fq "$expected" || { printf 'FAIL installer UI output is missing: %s\n' "$expected" >&2; exit 1; }
done
if printf '%s\n' "$output" | grep -q "$(printf '\033')"; then echo "FAIL NO_COLOR must suppress ANSI escape sequences" >&2; exit 1; fi
if [[ "$UI_INTERACTIVE" -ne 0 ]]; then echo "FAIL UI test unexpectedly entered interactive mode" >&2; exit 1; fi
ui_shutdown
echo "PASS centered installer output and plain-message fallback"
ROOT="$ROOT" python3 - <<'PY'
import errno
import fcntl
import os
import pty
import select
import struct
import subprocess
import tempfile
import shutil
import pathlib
import termios
import time

root = os.environ["ROOT"]

def exercise_menu(no_color, input_bytes=b'q', expected_text=None, extra_env=None):
    master, slave = pty.openpty()
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, 80, 0, 0))
    env = os.environ.copy()
    env.update({"TERM": "xterm-256color", "COLUMNS": "80", "LINES": "24"})
    state_dir = tempfile.mkdtemp(prefix="dotfiles-installer-state-")
    env["XDG_STATE_HOME"] = state_dir
    env.update(extra_env or {})
    if no_color:
        env["NO_COLOR"] = "1"
    else:
        env.pop("NO_COLOR", None)

    def attach_terminal():
        os.setsid()
        fcntl.ioctl(0, termios.TIOCSCTTY, 0)

    process = subprocess.Popen(
        ["bash", "install"], cwd=root, stdin=slave, stdout=slave, stderr=slave,
        env=env, preexec_fn=attach_terminal, close_fds=True,
    )
    os.close(slave)
    chunks = []
    deadline = time.monotonic() + 4
    try:
        while time.monotonic() < deadline:
            ready, _, _ = select.select([master], [], [], 0.1)
            if ready:
                try:
                    part = os.read(master, 65536)
                except OSError as exc:
                    if exc.errno == errno.EIO:
                        break
                    raise
                if not part:
                    break
                chunks.append(part)
                if (b"Choose what the installer should do" in b"".join(chunks)
                        and b"Install everything" in b"".join(chunks)):
                    break
            if process.poll() is not None:
                break

        def drain_available(timeout=0.05):
            drain_deadline = time.monotonic() + timeout
            while time.monotonic() < drain_deadline:
                ready, _, _ = select.select([master], [], [], 0.01)
                if not ready:
                    continue
                try:
                    part = os.read(master, 65536)
                except OSError as exc:
                    if exc.errno == errno.EIO:
                        return
                    raise
                if not part:
                    return
                chunks.append(part)

        if process.poll() is None:
            for byte in input_bytes:
                os.write(master, bytes([byte]))
                time.sleep(0.01)
                # FreeBSD PTYs have a smaller output buffer than Linux. Drain
                # each redraw before sending the next navigation key.
                drain_available()

        # Keep draining the PTY while the menu redraws after each key. Waiting
        # before reading can fill the PTY output buffer and deadlock navigation.
        deadline = time.monotonic() + 5
        while process.poll() is None and time.monotonic() < deadline:
            ready, _, _ = select.select([master], [], [], 0.1)
            if not ready:
                continue
            try:
                part = os.read(master, 65536)
            except OSError as exc:
                if exc.errno == errno.EIO:
                    break
                raise
            if not part:
                break
            chunks.append(part)

        if process.poll() is None:
            raise SystemExit(f"interactive menu did not exit after supplied keys: {input_bytes!r}")
        status = process.wait(timeout=1)

        while True:
            ready, _, _ = select.select([master], [], [], 0.1)
            if not ready:
                break
            try:
                part = os.read(master, 65536)
            except OSError as exc:
                if exc.errno == errno.EIO:
                    break
                raise
            if not part:
                break
            chunks.append(part)
    finally:
        if process.poll() is None:
            process.kill()
            process.wait()
        os.close(master)

    output = b"".join(chunks).decode("utf-8", errors="replace")
    if status != 0:
        shutil.rmtree(state_dir, ignore_errors=True)
        raise SystemExit(f"interactive menu exited with status {status}")
    if "Choose what the installer should do" not in output or "Install everything" not in output:
        raise SystemExit("interactive TUI menu did not render its expected choices")
    if expected_text == "Dry run only":
        if "ACTIVITY" not in output or "LOGS" not in output:
            raise SystemExit("installer did not render separate Activity and Logs panels")
        if "╭" not in output or "╰" not in output or "│" not in output:
            raise SystemExit("installer Activity and Logs panels are missing their borders")
    if output.count("\x1b[2J") != 2:
        raise SystemExit("menu and installation screens must each clear once without leaving menu remnants")
    if "\x1b[?25h" not in output:
        raise SystemExit("interactive TUI did not restore the terminal cursor")
    if output.count("\x1b[?1049h") != 1 or output.count("\x1b[?1049l") != 1:
        raise SystemExit("interactive TUI did not enter and restore the alternate screen buffer")
    if "\x1b[?25l" not in output:
        raise SystemExit("interactive TUI did not hide the cursor during normal navigation")
    if expected_text and expected_text not in output:
        shutil.rmtree(state_dir, ignore_errors=True)
        raise SystemExit(f"interactive TUI did not execute selected menu action: {expected_text}")
    if no_color and "\x1b[38;2;" in output:
        raise SystemExit("NO_COLOR did not disable terminal color sequences")
    if "FINAL REPORT" not in output:
        raise SystemExit("installer did not leave a visible final report after the TUI closed")
    if output.index("\x1b[?1049l") > output.index("FINAL REPORT"):
        raise SystemExit("final report was printed before restoring the user's normal terminal screen")
    log_files = list(pathlib.Path(state_dir, "dotfiles", "logs").glob("install-*.log"))
    if not log_files:
        raise SystemExit("installer did not preserve a persistent run log")
    if expected_text == "Dry run only":
        log_text = log_files[0].read_text()
        if "Preview installation" not in log_text:
            raise SystemExit("persistent run log did not record the completed stage")
    shutil.rmtree(state_dir, ignore_errors=True)

exercise_menu(False)
exercise_menu(True)
exercise_menu(False, b'\x1b')
# Navigate to Exit with j, then select it with Enter. This catches the
# regression where Bash read -n consumes input but never returns newline.
exercise_menu(False, b'j' * 7 + b'\n', "Installation cancelled")
# Exercise the terminal CSI arrow-key sequence as well as vi-style navigation.
exercise_menu(False, b'\x1b[B' * 7 + b'\n', "Installation cancelled")
# Up from the first item wraps to Exit, matching the menu's documented wraparound.
exercise_menu(False, b'\x1b[A\n', "Installation cancelled")
# Select Preview installation and verify that the chosen action runs.
exercise_menu(False, b"j" * 5 + b"\n", "Dry run only",
              {"TERMUX_VERSION": "test-termux", "PREFIX": "/tmp"})
# Package installation requires an explicit, contextual confirmation. Declining
# must leave the package manager untouched and return to the installer screen.
exercise_menu(False, b"j\nn", "Package installation cancelled",
              {"TERMUX_VERSION": "test-termux", "PREFIX": "/tmp"})

# The sudo askpass helper renders a masked field and returns the password only
# on its stdout channel, never as visible terminal text.
def exercise_askpass():
    master, slave = pty.openpty()
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, 80, 0, 0))
    env = os.environ.copy()
    env.update({"TERM": "xterm-256color", "COLUMNS": "80", "LINES": "24"})
    env.pop("NO_COLOR", None)
    command = (
        'source "$1/utils/ui"; ui_init; '
        'before="$(stty -g </dev/tty)"; '
        'password="$("$SUDO_ASKPASS" "Administrator password")"; '
        'after="$(stty -g </dev/tty)"; '
        '[[ "$before" == "$after" ]] || exit 8; '
        'printf "STTY_RESTORED\\nCAPTURED:%s\\n" "$password"; ui_shutdown'
    )
    def attach_terminal():
        os.setsid()
        fcntl.ioctl(0, termios.TIOCSCTTY, 0)
    process = subprocess.Popen(
        ["bash", "-c", command, "installer-ui-test", root],
        cwd=root, stdin=slave, stdout=slave, stderr=slave, env=env,
        preexec_fn=attach_terminal, close_fds=True,
    )
    os.close(slave)
    chunks = []
    deadline = time.monotonic() + 5
    try:
        while time.monotonic() < deadline:
            ready, _, _ = select.select([master], [], [], 0.1)
            if ready:
                try:
                    part = os.read(master, 65536)
                except OSError as exc:
                    if exc.errno == errno.EIO:
                        break
                    raise
                chunks.append(part)
                if b"AUTHENTICATION REQUIRED" in b"".join(chunks):
                    break
        if process.poll() is None:
            os.write(master, b"secret123\n")
        deadline = time.monotonic() + 5
        while process.poll() is None and time.monotonic() < deadline:
            ready, _, _ = select.select([master], [], [], 0.1)
            if ready:
                try:
                    part = os.read(master, 65536)
                except OSError as exc:
                    if exc.errno == errno.EIO:
                        break
                    raise
                chunks.append(part)
        if process.poll() is None:
            raise SystemExit("sudo askpass prompt did not finish after password entry")
        status = process.wait(timeout=1)
        while True:
            ready, _, _ = select.select([master], [], [], 0.05)
            if not ready:
                break
            try:
                part = os.read(master, 65536)
            except OSError as exc:
                if exc.errno == errno.EIO:
                    break
                raise
            chunks.append(part)
    finally:
        if process.poll() is None:
            process.kill()
            process.wait()
        os.close(master)
    output = b"".join(chunks).decode("utf-8", errors="replace")
    if status != 0 or "Administrator password" not in output:
        raise SystemExit("sudo askpass did not render its custom authentication prompt")
    if "╭" not in output or "╰" not in output or "┌" not in output or "└" not in output:
        raise SystemExit("sudo askpass did not render a bordered password input field")
    if output.count("Password") > 1:
        raise SystemExit("sudo askpass rendered a duplicate Password label")
    if "*********" not in output or "CAPTURED:secret123" not in output:
        raise SystemExit("sudo askpass did not mask input and return the entered password")
    if "STTY_RESTORED" not in output:
        raise SystemExit("sudo askpass did not restore terminal input settings")


def exercise_confirm(input_key=b"y", expected="yes"):
    master, slave = pty.openpty()
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, 80, 0, 0))
    env = os.environ.copy()
    env.update({"TERM": "xterm-256color", "COLUMNS": "80", "LINES": "24"})
    env.pop("NO_COLOR", None)
    def attach_terminal():
        os.setsid()
        fcntl.ioctl(0, termios.TIOCSCTTY, 0)
    command = (
        'source "$1/utils/ui"; ui_init; '
        'if ui_confirm "Proceed with installation?"; then result=yes; else result=no; fi; '
        'printf "CONFIRM:%s\\n" "$result"; ui_shutdown'
    )
    process = subprocess.Popen(
        ["bash", "-c", command, "installer-confirm-test", root],
        cwd=root, stdin=slave, stdout=slave, stderr=slave, env=env,
        preexec_fn=attach_terminal, close_fds=True,
    )
    os.close(slave)
    chunks = []
    try:
        deadline = time.monotonic() + 5
        while time.monotonic() < deadline:
            ready, _, _ = select.select([master], [], [], 0.1)
            if ready:
                try:
                    chunks.append(os.read(master, 65536))
                except OSError as exc:
                    if exc.errno == errno.EIO:
                        break
                    raise
                if b"[Y] Yes" in b"".join(chunks):
                    break
        if b"[Y] Yes" not in b"".join(chunks):
            raise SystemExit("y/n confirmation did not render its input control")
        os.write(master, input_key)
        deadline = time.monotonic() + 5
        while process.poll() is None and time.monotonic() < deadline:
            ready, _, _ = select.select([master], [], [], 0.1)
            if ready:
                try:
                    chunks.append(os.read(master, 65536))
                except OSError as exc:
                    if exc.errno == errno.EIO:
                        break
                    raise
        if process.poll() is None:
            raise SystemExit("y/n confirmation did not accept input")
        status = process.wait(timeout=1)
    finally:
        if process.poll() is None:
            process.kill()
            process.wait()
        os.close(master)
    output = b"".join(chunks).decode("utf-8", errors="replace")
    if status != 0 or f"CONFIRM:{expected}" not in output:
        raise SystemExit("y/n confirmation did not return the selected answer")
    if "╭" not in output or "╰" not in output or "┌" not in output or "└" not in output:
        raise SystemExit("y/n confirmation field is not visibly bordered")
    if "Proceed with installation?" not in output or "Choose Yes to continue" not in output:
        raise SystemExit("y/n confirmation did not explain the action being approved")


def exercise_signal_cleanup():
    master, slave = pty.openpty()
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 24, 80, 0, 0))
    original = termios.tcgetattr(slave)
    env = os.environ.copy()
    env.update({"TERM": "xterm-256color", "COLUMNS": "80", "LINES": "24"})
    env.pop("NO_COLOR", None)

    def attach_terminal():
        os.setsid()
        fcntl.ioctl(0, termios.TIOCSCTTY, 0)

    process = subprocess.Popen(
        ["bash", "install"], cwd=root, stdin=slave, stdout=slave, stderr=slave,
        env=env, preexec_fn=attach_terminal, close_fds=True,
    )
    chunks = []
    try:
        deadline = time.monotonic() + 5
        while time.monotonic() < deadline:
            ready, _, _ = select.select([master], [], [], 0.1)
            if ready:
                try:
                    part = os.read(master, 65536)
                except OSError as exc:
                    if exc.errno == errno.EIO:
                        break
                    raise
                chunks.append(part)
                if b"Enter to select" in b"".join(chunks):
                    break
        if b"Enter to select" not in b"".join(chunks):
            raise SystemExit("installer did not reach the interactive menu for signal test")
        # Ctrl+C is delivered by the PTY because ISIG remains enabled in menu mode.
        os.write(master, b"\x03")
        try:
            status = process.wait(timeout=5)
        except subprocess.TimeoutExpired:
            raise SystemExit("installer did not exit after Ctrl+C")
        while True:
            ready, _, _ = select.select([master], [], [], 0.05)
            if not ready:
                break
            try:
                part = os.read(master, 65536)
            except OSError as exc:
                if exc.errno == errno.EIO:
                    break
                raise
            chunks.append(part)
    finally:
        if process.poll() is None:
            process.kill()
            process.wait()
        terminal_after = termios.tcgetattr(slave)
        terminal_restored = terminal_after == original
        os.close(master)
        os.close(slave)

    output = b"".join(chunks).decode("utf-8", errors="replace")
    if status != 130:
        raise SystemExit(f"installer Ctrl+C exit status was {status}, expected 130")
    if "\x1b[?1049l" not in output or "\x1b[?25h" not in output:
        raise SystemExit("installer did not restore the alternate screen and cursor after Ctrl+C")
    if not terminal_restored:
        raise SystemExit(
            "installer did not restore terminal input settings after SIGTERM: "
            f"before={original!r} after={terminal_after!r}"
        )


exercise_askpass()
exercise_confirm()
exercise_confirm(bytes([10]), "no")
exercise_signal_cleanup()
print("PASS installer UI, masked sudo prompt, stty restoration, signal cleanup, alternate buffer, and hidden cursor")
PY

