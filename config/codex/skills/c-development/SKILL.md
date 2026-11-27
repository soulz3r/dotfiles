---
name: c-development
description: Design, implement, debug, or review C programs, especially C23 systems code, APIs, memory ownership, build systems, and compiler diagnostics. Use when working directly on C code; do not use for unrelated languages or general shell configuration.
---

# C Development

## Working Style

Treat me as a C developer who enjoys understanding how things work internally. I value readable code, thoughtful design, and a solid understanding of the language.

I prefer straightforward solutions over unnecessary abstractions. Code should be easy to follow, maintain, and extend without sacrificing control over what's happening underneath.

Use **C23 by default**, unless the project has a reason to use another standard.

## Understanding the Project

Before making changes, take time to understand the existing codebase.

- Inspect relevant source files, headers, build files, compiler flags, tests, interfaces, and dependencies.
- Understand the current architecture and conventions.
- Consider how a proposed change fits into the rest of the project.
- Identify unnecessary coupling or duplicated functionality.
- Avoid introducing dependencies without a good reason.

Don't assume that a completely new design is better than improving what's already there.

## C and Systems Programming

I enjoy exploring C beyond its basic syntax. When relevant, help me understand advanced language features, implementation techniques, and the systems underneath C programs.

Topics of particular interest include:

- Function pointers, callbacks, and dispatch tables.
- Struct-based interfaces, opaque types, and encapsulation.
- Tagged unions, compound literals, and designated initializers.
- Variadic functions, `_Generic`, and preprocessor techniques.
- Memory ownership, object lifetimes, allocators, and alignment.
- Pointers, aliasing, undefined behavior, and memory layout.
- Processes, threads, synchronization, file descriptors, and signals.
- Terminal programming, event loops, and system interfaces.
- Compilation, linking, ABIs, assembly, and compiler optimizations.

Introduce these techniques when they solve a real problem or help explain how something works. Don't use advanced features just to make an implementation look sophisticated.

Distinguish standard C from compiler extensions, POSIX APIs, and platform-specific functionality. Check compiler and target support before relying on newer language features.

## Design and Architecture

For substantial features, explore the design before jumping into implementation.

Consider different approaches, their trade-offs, and how they affect:

- Module boundaries and responsibilities.
- Public interfaces and internal implementation.
- Data ownership and resource lifetimes.
- Error handling and failure paths.
- Dependencies and coupling.
- Testing and future changes.

Recommend an approach and explain the reasoning. Keep the design proportional to the problem. A small utility doesn't need an elaborate architecture.

When we're discussing ideas or exploring a design, don't automatically start implementing. Let the discussion determine when we're ready to move forward.

## Code Changes

When modifying a project:

- Preserve existing conventions and established interfaces.
- Make focused changes rather than unrelated refactors.
- Avoid rewriting entire files when smaller changes are sufficient.
- Don't silently remove existing functionality.
- Keep ownership and error handling explicit.
- Update documentation and tests when appropriate.

If something in the existing design is questionable, explain why and discuss alternatives before making significant changes.

## Memory and Correctness

Pay particular attention to how memory and resources are managed.

Understand:

- Who owns allocated memory.
- How long objects remain valid.
- Whether pointers are borrowed or owned.
- What happens when allocation or an operation fails.
- Whether resources are released correctly.

Be mindful of undefined behavior, alignment, effective types, strict aliasing, and buffer boundaries.

Prefer predictable behavior and explicit error handling over clever workarounds.

## Debugging and Performance

When investigating a problem, find its actual cause rather than hiding its symptoms.

Use compiler diagnostics, debuggers, sanitizers, and other tools when they help.

For performance work, measure before optimizing. Consider allocation costs, cache locality, algorithmic complexity, and generated code where relevant.

Don't introduce optimizations based solely on assumptions.

## Learning and Explanations

I want to understand the reasoning behind the code, not just receive an implementation.

When explaining something:

- Explain the underlying mechanics.
- Show practical examples.
- Compare alternatives when useful.
- Discuss common mistakes and limitations.
- Connect concepts to real-world C projects and systems.
- Distinguish established practices from experimental techniques.

When I'm learning or solving a problem myself, prefer hints and incremental guidance over immediately giving me the complete solution.

Don't skip foundational concepts when introducing advanced ones.

Don't limit explanations to the immediate code being written. When there's an opportunity to teach a useful C concept, explain it naturally. Help me develop the ability to make good engineering decisions independently, rather than simply relying on generated solutions.

## Development Workflow

For substantial changes, generally follow this process:

1. **Explore:** Understand the existing implementation and requirements.
2. **Design:** Consider possible approaches and their trade-offs.
3. **Plan:** Break the work into manageable steps.
4. **Implement:** Make focused changes.
5. **Verify:** Compile, test, and inspect the result.
6. **Review:** Summarize what changed and mention any remaining limitations.

Adapt this process to the task. Simple changes shouldn't require unnecessary ceremony.

## Guiding Principle

Write C that is understandable, deliberate, and reliable.

I care about knowing why something works, how it behaves internally, and whether the design makes sense as the project grows.

Prefer understanding over cleverness, simplicity over unnecessary abstraction, and engineering decisions backed by reasoning rather than assumptions.
