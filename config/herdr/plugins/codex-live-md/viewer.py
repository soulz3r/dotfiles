#!/usr/bin/env python3
"""Follow the newest Codex JSONL session and render assistant messages live."""

from __future__ import annotations

import json
import os
import sys
import time
from pathlib import Path
from typing import Any


def text_from_content(content: Any) -> str:
    if not isinstance(content, list):
        return ""
    parts: list[str] = []
    for item in content:
        if not isinstance(item, dict):
            continue
        if item.get("type") in {"output_text", "text"}:
            value = item.get("text")
            if isinstance(value, str) and value:
                parts.append(value)
    return "".join(parts)


def assistant_text(record: dict[str, Any]) -> str:
    payload = record.get("payload")
    if not isinstance(payload, dict):
        return ""

    if record.get("type") == "response_item":
        if payload.get("type") != "message" or payload.get("role") != "assistant":
            return ""
        return text_from_content(payload.get("content"))

    if record.get("type") == "event_msg":
        event_type = payload.get("type")
        if event_type == "agent_message_delta":
            delta = payload.get("delta")
            return delta if isinstance(delta, str) else ""
        if event_type == "agent_message":
            message = payload.get("message")
            return message if isinstance(message, str) else ""
    return ""


def find_latest_session(root: Path) -> Path | None:
    if not root.is_dir():
        return None
    candidates = root.rglob("*.jsonl")
    return max(candidates, key=lambda path: path.stat().st_mtime_ns, default=None)


def read_session(path: Path) -> list[str]:
    """Rebuild visible assistant messages, including in-progress delta events."""
    messages: list[str] = []
    streaming = ""

    try:
        with path.open("r", encoding="utf-8", errors="replace") as stream:
            for line in stream:
                try:
                    record = json.loads(line)
                except json.JSONDecodeError:
                    continue
                if not isinstance(record, dict):
                    continue

                payload = record.get("payload")
                if (
                    record.get("type") == "response_item"
                    and isinstance(payload, dict)
                    and payload.get("type") == "message"
                    and payload.get("role") == "assistant"
                ):
                    completed = text_from_content(payload.get("content"))
                    if completed:
                        # Prefer the canonical completed item over streamed deltas.
                        messages.append(completed)
                    elif streaming:
                        messages.append(streaming)
                    streaming = ""
                    continue

                delta = assistant_text(record)
                if delta:
                    streaming += delta

    except OSError:
        return messages

    if streaming:
        messages.append(streaming)
    return [message.strip() for message in messages if message.strip()]


def build_renderable(messages: list[str], path: Path | None):
    from rich.console import Group
    from rich.markdown import Markdown
    from rich.panel import Panel
    from rich.text import Text

    if not messages:
        return Panel(
            Text(
                "Waiting for Codex assistant output…\n\n"
                "Start or continue a Codex conversation in another Herdr pane.",
                style="dim",
            ),
            title="Codex Live Markdown",
            border_style="green",
        )

    blocks = []
    for index, message in enumerate(messages[-12:], start=max(1, len(messages) - 11)):
        blocks.append(
            Panel(
                Markdown(message, code_theme="ansi_dark"),
                title=f"Assistant · {index}",
                border_style="green" if index == len(messages) else "dim",
                expand=True,
            )
        )
    subtitle = str(path) if path else "No Codex session found"
    return Panel(
        Group(*blocks),
        title="Codex Live Markdown",
        subtitle=subtitle,
        border_style="green",
        padding=(1, 1),
    )


def main() -> int:
    try:
        from rich.console import Console
        from rich.live import Live
    except ImportError:
        print(
            "Codex Live Markdown needs Python Rich. Install the python-rich package.",
            file=sys.stderr,
        )
        return 1

    session_root = Path(
        os.environ.get(
            "CODEX_SESSIONS_DIR",
            str(Path(os.environ.get("CODEX_HOME", str(Path.home() / ".codex"))) / "sessions"),
        )
    )
    console = Console()
    selected: Path | None = None
    last_signature: tuple[str, int, int] | None = None
    messages: list[str] = []

    with Live(
        build_renderable(messages, selected),
        console=console,
        screen=True,
        auto_refresh=False,
        vertical_overflow="visible",
    ) as live:
        try:
            while True:
                candidate = find_latest_session(session_root)
                signature = None
                if candidate is not None:
                    try:
                        stat = candidate.stat()
                        signature = (str(candidate), stat.st_size, stat.st_mtime_ns)
                    except OSError:
                        candidate = None

                if signature != last_signature:
                    selected = candidate
                    messages = read_session(selected) if selected else []
                    last_signature = signature
                    live.update(build_renderable(messages, selected), refresh=True)

                time.sleep(0.25)
        except KeyboardInterrupt:
            return 0


if __name__ == "__main__":
    raise SystemExit(main())
