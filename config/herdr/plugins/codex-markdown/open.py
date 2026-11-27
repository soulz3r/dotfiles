#!/usr/bin/env python3
"""Open the Codex Markdown pane over the currently focused Herdr pane."""

from __future__ import annotations

import os
import subprocess
import sys

PLUGIN_ID = "soulz3r.codex-markdown"


def main() -> int:
    pane_id = os.environ.get("HERDR_PANE_ID") or os.environ.get("HERDR_ACTIVE_PANE_ID")
    if not pane_id:
        print("Codex Markdown: Herdr did not provide the focused pane ID.", file=sys.stderr)
        return 1

    herdr = os.environ.get("HERDR_BIN_PATH", "herdr")
    command = [
        herdr, "plugin", "pane", "open",
        "--plugin", PLUGIN_ID,
        "--entrypoint", "viewer",
        "--placement", "overlay",
        "--target-pane", pane_id,
        "--env", f"CODEX_TARGET_PANE_ID={pane_id}",
        "--focus",
    ]
    workspace_id = os.environ.get("HERDR_WORKSPACE_ID")
    if workspace_id:
        command.extend(["--workspace", workspace_id])
    return subprocess.run(command, check=False).returncode


if __name__ == "__main__":
    raise SystemExit(main())
