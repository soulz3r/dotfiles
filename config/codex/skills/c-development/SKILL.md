---
name: c-development
description: Design, implement, debug, or review C programs, especially C23 systems code, APIs, memory ownership, build systems, and compiler diagnostics. Use when working directly on C code; do not use for unrelated languages or general shell configuration.
---

# C Development

1. Inspect the existing code, headers, build files, compiler flags, and tests before suggesting changes.
2. Follow the project's C standard. Prefer C23 when explicitly supported; do not assume every compiler or target supports every C23 feature.
3. Keep functions cohesive, interfaces explicit, and ownership and lifetimes easy to audit.
4. Handle allocation, I/O, and system-call failures. Make cleanup paths correct and predictable.
5. Avoid undefined behavior, unnecessary macros, hidden global state, and object-oriented patterns that do not fit C.
6. Prefer standard C and existing project dependencies over adding libraries.
7. For debugging, reproduce the failure and inspect it with compiler diagnostics, sanitizers, or the configured debugger where available.
8. Run the narrowest relevant tests and build targets, then report exactly what was verified.
9. When the user is learning, explain the underlying concept and offer a hint before presenting a full replacement implementation unless they request the full solution.
