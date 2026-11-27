import importlib.util
import json
import tempfile
import unittest
from pathlib import Path

MODULE_PATH = Path(__file__).with_name("viewer.py")
SPEC = importlib.util.spec_from_file_location("codex_live_viewer", MODULE_PATH)
viewer = importlib.util.module_from_spec(SPEC)
assert SPEC and SPEC.loader
SPEC.loader.exec_module(viewer)


class CodexViewerTests(unittest.TestCase):
    def test_extracts_assistant_output_text(self):
        record = {
            "type": "response_item",
            "payload": {
                "type": "message",
                "role": "assistant",
                "content": [
                    {"type": "output_text", "text": "# Hello\n"},
                    {"type": "output_text", "text": "World"},
                ],
            },
        }
        self.assertEqual(viewer.assistant_text(record), "# Hello\nWorld")

    def test_ignores_non_assistant_and_tool_items(self):
        record = {
            "type": "response_item",
            "payload": {
                "type": "message",
                "role": "user",
                "content": [{"type": "input_text", "text": "secret"}],
            },
        }
        self.assertEqual(viewer.assistant_text(record), "")

    def test_streams_deltas_and_uses_completed_message(self):
        records = [
            {"type": "event_msg", "payload": {"type": "agent_message_delta", "delta": "Hello "}},
            {"type": "event_msg", "payload": {"type": "agent_message_delta", "delta": "world"}},
            {
                "type": "response_item",
                "payload": {
                    "type": "message",
                    "role": "assistant",
                    "content": [{"type": "output_text", "text": "Hello world"}],
                },
            },
        ]
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "session.jsonl"
            path.write_text("\n".join(json.dumps(item) for item in records) + "\n")
            self.assertEqual(viewer.read_session(path), ["Hello world"])

    def test_keeps_in_progress_delta(self):
        records = [
            {"type": "event_msg", "payload": {"type": "agent_message_delta", "delta": "Live "}},
            {"type": "event_msg", "payload": {"type": "agent_message_delta", "delta": "text"}},
        ]
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "session.jsonl"
            path.write_text("\n".join(json.dumps(item) for item in records) + "\n")
            self.assertEqual(viewer.read_session(path), ["Live text"])


if __name__ == "__main__":
    unittest.main()
