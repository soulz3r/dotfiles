import importlib.util
import unittest
from pathlib import Path

MODULE_PATH = Path(__file__).resolve().parents[1] / "viewer.py"
spec = importlib.util.spec_from_file_location("codex_markdown_viewer", MODULE_PATH)
viewer = importlib.util.module_from_spec(spec)
spec.loader.exec_module(viewer)


class AssistantFinalTextTests(unittest.TestCase):
    def record(self, *, role="assistant", status="completed", phase="final_answer", content=None):
        return {
            "type": "response_item",
            "payload": {
                "type": "message",
                "id": "msg-test",
                "role": role,
                "status": status,
                "phase": phase,
                "content": content or [{"type": "output_text", "text": "# Hello\n\nWorld"}],
            },
        }

    def test_extracts_completed_final_assistant_message(self):
        self.assertEqual(
            viewer.assistant_final_text(self.record()),
            ("msg-test", "# Hello\n\nWorld"),
        )

    def test_ignores_user_messages(self):
        self.assertIsNone(viewer.assistant_final_text(self.record(role="user")))

    def test_ignores_incomplete_messages(self):
        self.assertIsNone(viewer.assistant_final_text(self.record(status="in_progress")))

    def test_ignores_non_final_assistant_messages(self):
        self.assertIsNone(viewer.assistant_final_text(self.record(phase="analysis")))

    def test_ignores_event_msg_duplicates(self):
        record = self.record()
        record["type"] = "event_msg"
        self.assertIsNone(viewer.assistant_final_text(record))

    def test_joins_multiple_text_content_parts(self):
        record = self.record(content=[
            {"type": "output_text", "text": "first "},
            {"type": "output_text", "text": "second"},
        ])
        self.assertEqual(
            viewer.assistant_final_text(record),
            ("msg-test", "first second"),
        )

    def test_ignores_empty_text(self):
        record = self.record(content=[{"type": "output_text", "text": "  "}])
        self.assertIsNone(viewer.assistant_final_text(record))


if __name__ == "__main__":
    unittest.main()
