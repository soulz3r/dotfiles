# Codex Markdown

A Herdr terminal-pane plugin that follows the Codex session attached to the currently focused pane and renders completed final answers with Glow.

## Requirements

- Herdr 0.9.0 or newer
- Python 3.10+
- Codex CLI
- Glow and less
- Codex launched with `codex --no-daemon` so Herdr receives the pane's session UUID

The plugin reads Codex JSONL transcripts read-only. It never starts another Codex process, creates a thread, or changes the native Codex TUI.

## Install

From the dotfiles repository root:

```sh
./install i
herdr plugin link "$PWD/config/herdr/plugins/codex-markdown"
herdr server reload-config
```

The dotfiles Herdr config binds `prefix+shift+m` to this plugin. The existing FEV binding at `prefix+m` is unchanged.

## Use

1. Start or restart the Codex pane with `codex --no-daemon`.
2. Focus that Codex pane.
3. Press `Ctrl+Space`, then `Shift+M`.
4. The viewer opens as an overlay and renders the session's completed final answers.
5. Press `Ctrl+C` to leave follow mode and scroll with less; press `q` to close the viewer.

The viewer selects the session by asking Herdr for the focused pane's `agent_session` UUID. It does not select the newest JSONL file.

## Streaming limitation

The Codex 0.172.0 JSONL records observed during development contain completed assistant messages, but no incremental text-delta events. The viewer therefore refreshes when each final answer is committed to the transcript. It does not claim token-by-token streaming.

## Tests

```sh
python3 -m unittest discover -s config/herdr/plugins/codex-markdown/tests -v
python3 -m py_compile config/herdr/plugins/codex-markdown/open.py config/herdr/plugins/codex-markdown/viewer.py
```
