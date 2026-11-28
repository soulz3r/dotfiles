#!/usr/bin/env python3
"""Apply the dotfiles Vim-navigation layer to an editable BoxTube checkout."""

from __future__ import annotations

import sys
from pathlib import Path


def replace_once(path: Path, old: str, new: str) -> None:
    source = path.read_text(encoding="utf-8")
    if new in source:
        return
    if old not in source:
        raise RuntimeError(f"Expected upstream source pattern was not found: {path}")
    path.write_text(source.replace(old, new, 1), encoding="utf-8")


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: apply-vim-bindings.py BOXTUBE_CHECKOUT", file=sys.stderr)
        return 2

    root = Path(sys.argv[1]).resolve()
    app = root / "boxtube" / "app.py"
    player = root / "boxtube" / "player_screen.py"
    docs = root / "docs" / "usage.md"

    try:
        replace_once(
            app,
            """        Binding("right", "grid_move('right')", "", show=False),
""",
            """        Binding("right", "grid_move('right')", "", show=False),
        Binding("h", "grid_move('left')", "", show=False),
        Binding("j", "grid_move('down')", "", show=False),
        Binding("k", "grid_move('up')", "", show=False),
        Binding("l", "grid_move('right')", "", show=False),
        Binding("ctrl+d", "grid_page_move('down')", "", show=False),
        Binding("ctrl+u", "grid_page_move('up')", "", show=False),
        Binding("shift+g", "grid_end", "Last video", show=False),
""",
        )
        replace_once(
            app,
            '        self._channel_tab = "videos"\n',
            '        self._channel_tab = "videos"\n'
            '        self._vim_g_pending = False\n'
            '        self._vim_g_deadline = 0.0\n',
        )
        replace_once(
            app,
            "    def _request_thumb_scan(self) -> None:\n",
            '''    def on_key(self, event) -> None:
        """Recognize the Vim-style gg sequence without stealing search input."""
        if isinstance(self.focused, Input) or self.focused not in self._cards:
            self._vim_g_pending = False
            return
        if event.key != "g":
            self._vim_g_pending = False
            return

        now = time.monotonic()
        if self._vim_g_pending and now <= self._vim_g_deadline:
            self._vim_g_pending = False
            self.action_grid_home()
        else:
            self._vim_g_pending = True
            self._vim_g_deadline = now + 0.45

    def action_grid_home(self) -> None:
        if self._cards:
            self._cards[0].focus()
            self._cards[0].scroll_visible()
            self._request_thumb_scan()

    def action_grid_end(self) -> None:
        if self._cards:
            self._cards[-1].focus()
            self._cards[-1].scroll_visible()
            self._request_thumb_scan()

    def action_grid_page_move(self, direction: str) -> None:
        cards = self._cards
        if not cards:
            return

        current = self.focused
        index = cards.index(current) if current in cards else 0
        viewport_height = max(1, self.query_one("#grid", VerticalScroll).size.height)
        card_height = max(1, cards[0].size.height)
        half_page_rows = max(1, viewport_height // card_height // 2)
        offset = max(1, self._cols) * half_page_rows
        target = max(0, min(len(cards) - 1, index + (offset if direction == "down" else -offset)))
        cards[target].focus()
        cards[target].scroll_visible()
        self._request_thumb_scan()

    def _request_thumb_scan(self) -> None:
''',
        )
        replace_once(
            player,
            '        Binding("right", "forward", "+5s", show=True),\n',
            '        Binding("right", "forward", "+5s", show=True),\n'
            '        Binding("h", "back", "-5s", show=False),\n'
            '        Binding("l", "forward", "+5s", show=False),\n'
            '        Binding("k", "vol_up", "Vol+", show=False),\n'
            '        Binding("j", "vol_down", "Vol-", show=False),\n',
        )
        replace_once(
            docs,
            "| `↑` `↓` `←` `→` | Move through the video grid |\n",
            "| `↑` `↓` `←` `→` | Move through the video grid |\n"
            "| `h` / `j` / `k` / `l` | Vim-style left / down / up / right navigation |\n"
            "| `gg` / `G` | Focus the first / last video |\n"
            "| `Ctrl+D` / `Ctrl+U` | Move down / up by half a page |\n",
        )
        replace_once(
            docs,
            "| Skip back / forward 5s | click ⏮ / ⏭ | `←` / `→` |\n",
            "| Skip back / forward 5s | click ⏮ / ⏭ | `←` / `→` or `h` / `l` |\n"
            "| Volume | click on the volume bar | `↑` / `↓` or `k` / `j` |\n",
        )
    except (OSError, RuntimeError) as exc:
        print(f"BoxTube Vim patch failed: {exc}", file=sys.stderr)
        return 1

    print("BoxTube Vim keybindings are up to date.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
