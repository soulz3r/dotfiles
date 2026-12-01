---
name: terminal-tools
description: Design or implement terminal applications and TUIs, especially native C tools with keyboard-driven interfaces, ANSI rendering, graphs, color systems, and animation. Use for terminal UI architecture and rendering work, not ordinary command-line scripts.
---

# Terminal Tools and TUIs

1. Start with the interaction model, terminal constraints, and core data model before choosing a rendering architecture.
2. Keep command parsing, application state, data collection, and rendering separate.
3. Prefer event-driven or timed non-blocking updates. Never let animation freeze input or data collection.
4. Handle terminal resize, alternate-screen cleanup, cursor restoration, signals, and interrupted exits.
5. Detect terminal capabilities and degrade gracefully when true color, Unicode, or animation is unavailable.
6. Make color contrast and information hierarchy more important than decoration.
7. Avoid full-screen redraw flicker. Use minimal updates or a deliberate frame strategy appropriate to the terminal.
8. Keep the application usable over SSH and in limited terminals; do not assume Kitty-specific features unless explicitly requested.
9. For C projects, follow the project's C standard and make resource ownership and cleanup explicit.
