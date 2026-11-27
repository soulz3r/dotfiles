from __future__ import annotations

import importlib.machinery
import importlib.util
import sys
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("codex-md")
LOADER = importlib.machinery.SourceFileLoader("codex_md", str(SCRIPT))
SPEC = importlib.util.spec_from_loader("codex_md", LOADER)
assert SPEC and SPEC.loader
codex_md = importlib.util.module_from_spec(SPEC)
sys.modules[SPEC.name] = codex_md
SPEC.loader.exec_module(codex_md)


class CodexMdTests(unittest.TestCase):
    def test_append_delta_preserves_stream_order(self):
        self.assertEqual(codex_md.append_delta("Hello", ", world"), "Hello, world")

    def test_append_delta_ignores_non_text_values(self):
        self.assertEqual(codex_md.append_delta("Hello", None), "Hello")

    def test_command_execution_status(self):
        message = {
            "method": "item/started",
            "params": {"item": {"type": "commandExecution", "command": ["git", "status"]}},
        }
        self.assertEqual(codex_md.event_text(message), "Running: git status")

    def test_turn_completion_status(self):
        message = {"method": "turn/completed", "params": {"turn": {"status": "completed"}}}
        self.assertEqual(codex_md.event_text(message), "Turn completed")

    def test_unknown_event_has_no_status(self):
        self.assertEqual(codex_md.event_text({"method": "unknown/event", "params": {}}), "")


if __name__ == "__main__":
    unittest.main()
