#!/usr/bin/env python3
"""Follow completed Codex final answers and render them through glow + less."""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import tempfile
import threading
from pathlib import Path
from typing import Any, TextIO

POLL_INTERVAL = 0.15


def fail(message: str, code: int = 1) -> int:
    print(f"\n\033[1;31mCodex Markdown\033[0m: {message}", file=sys.stderr)
    return code


def run_herdr(*args: str) -> subprocess.CompletedProcess[str]:
    executable = os.environ.get("HERDR_BIN_PATH", "herdr")
    return subprocess.run(
        [executable, *args], text=True, stdout=subprocess.PIPE,
        stderr=subprocess.PIPE, check=False,
    )


def get_codex_session(pane_id: str) -> str:
    result = run_herdr("pane", "get", pane_id)
    if result.returncode != 0:
        raise RuntimeError(result.stderr.strip() or "Could not inspect the source pane")
    try:
        pane = json.loads(result.stdout)
    except json.JSONDecodeError as exc:
        raise RuntimeError("Herdr returned invalid pane JSON") from exc

    session = pane.get("agent_session")
    if not isinstance(session, dict) and isinstance(pane.get("pane"), dict):
        session = pane["pane"].get("agent_session")
    # Herdr versions may return the session reference itself from pane get.
    if not isinstance(session, dict) and pane.get("kind") == "id":
        session = pane
    if not isinstance(session, dict):
        raise RuntimeError(
            "The selected pane is not a Codex pane with a tracked session. "
            "Start Codex with codex --no-daemon."
        )
    if session.get("agent") != "codex" or session.get("kind") != "id":
        raise RuntimeError(
            "Herdr has not reported a Codex session ID for this pane. "
            "Start Codex with codex --no-daemon."
        )
    value = session.get("value")
    if not isinstance(value, str) or not value:
        raise RuntimeError("The Codex pane has no session UUID")
    return value


def find_session_file(session_id: str) -> Path:
    root = Path.home() / ".codex" / "sessions"
    if not root.is_dir():
        raise RuntimeError(f"Codex sessions directory does not exist: {root}")
    matches = list(root.rglob(f"*{session_id}.jsonl"))
    if not matches:
        raise RuntimeError(f"No transcript found for Codex session {session_id}")
    if len(matches) > 1:
        matches.sort(key=lambda path: path.stat().st_mtime, reverse=True)
    return matches[0]


def assistant_final_text(record: dict[str, Any]) -> tuple[str, str] | None:
    """Return (message id, text) only for completed final assistant messages."""
    if record.get("type") != "response_item":
        return None
    payload = record.get("payload")
    if not isinstance(payload, dict) or payload.get("type") != "message":
        return None
    if payload.get("role") != "assistant":
        return None
    if payload.get("status") != "completed" or payload.get("phase") != "final_answer":
        return None

    parts = payload.get("content")
    if not isinstance(parts, list):
        return None
    text_parts = [
        part.get("text", "")
        for part in parts
        if isinstance(part, dict)
        and part.get("type") in {"output_text", "text"}
        and isinstance(part.get("text"), str)
    ]
    text = "".join(text_parts).strip()
    if not text:
        return None
    message_id = payload.get("id")
    if not isinstance(message_id, str) or not message_id:
        message_id = f"{record.get('timestamp', '')}:{hash(text)}"
    return message_id, text


def iter_completed_answers(stream: TextIO):
    for line in stream:
        try:
            record = json.loads(line)
        except json.JSONDecodeError:
            continue
        if isinstance(record, dict):
            answer = assistant_final_text(record)
            if answer is not None:
                yield answer


def render_markdown(markdown: str, width: int) -> str:
    result = subprocess.run(
        ["glow", "--style", "dark", "--width", str(width), "-"],
        input=markdown,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )
    if result.returncode != 0:
        detail = result.stderr.strip() or "glow failed to render Markdown"
        raise RuntimeError(detail)
    return result.stdout.rstrip() + "\n"


def append_answer(output: TextIO, markdown: str, width: int) -> None:
    rendered = render_markdown(markdown, width)
    output.write(
        "\n\033[1;32m  CODEX  \033[0m"
        "\033[2m────────────────────────────────────────\033[0m\n\n"
    )
    output.write(rendered)
    output.write("\n")
    output.flush()


def main() -> int:
    pane_id = os.environ.get("CODEX_TARGET_PANE_ID")
    if not pane_id:
        return fail("Missing source pane ID. Reopen the viewer from a Codex pane.")
    try:
        session_id = get_codex_session(pane_id)
        transcript = find_session_file(session_id)
    except RuntimeError as exc:
        return fail(str(exc))

    if shutil.which("glow") is None:
        return fail("glow is required. Run ./install i to install the configured package.")
    if shutil.which("less") is None:
        return fail("less is required but was not found on PATH.")

    width = max(40, shutil.get_terminal_size((100, 30)).columns - 4)
    state_dir = Path(os.environ.get("HERDR_PLUGIN_STATE_DIR", tempfile.gettempdir()))
    state_dir.mkdir(parents=True, exist_ok=True)
    fd, output_path = tempfile.mkstemp(prefix="codex-markdown-", suffix=".ansi", dir=state_dir)
    os.close(fd)
    stop = threading.Event()

    try:
        with open(output_path, "w", encoding="utf-8") as output, transcript.open(
            "r", encoding="utf-8"
        ) as source:
            output.write("\033[1;36m  CODEX MARKDOWN\033[0m\n")
            output.write("\033[2m  Session: " + session_id + "\033[0m\n")
            output.write(
                "\033[2m  Following completed final answers. "
                "Ctrl+C stops follow mode; q closes.\033[0m\n\n"
            )
            output.flush()

            seen: set[str] = set()
            for message_id, markdown in iter_completed_answers(source):
                if message_id in seen:
                    continue
                seen.add(message_id)
                append_answer(output, markdown, width)

            if not seen:
                output.write(
                    "\033[2m  Waiting for the next completed Codex response...\033[0m\n"
                )
                output.flush()

            def watch() -> None:
                while not stop.is_set():
                    line = source.readline()
                    if not line:
                        stop.wait(POLL_INTERVAL)
                        continue
                    try:
                        record = json.loads(line)
                    except json.JSONDecodeError:
                        continue
                    if not isinstance(record, dict):
                        continue
                    answer = assistant_final_text(record)
                    if answer is None:
                        continue
                    message_id, markdown = answer
                    if message_id in seen:
                        continue
                    seen.add(message_id)
                    try:
                        append_answer(output, markdown, width)
                    except RuntimeError as exc:
                        output.write(
                            f"\n\033[1;31mMarkdown render error: {exc}\033[0m\n"
                        )
                        output.flush()

            watcher = threading.Thread(target=watch, daemon=True)
            watcher.start()
            try:
                subprocess.run(["less", "-R", "+F", output_path], check=False)
            finally:
                stop.set()
                watcher.join(timeout=1.0)
    finally:
        try:
            os.unlink(output_path)
        except FileNotFoundError:
            pass
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
