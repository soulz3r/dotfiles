# Architecture

Status: proposed architecture, before implementation.

## Product definition

A terminal-first desktop launcher and file-manager shell built from existing,
focused tools:

- **fzf** provides fuzzy selection for applications.
- **Kitty** provides dedicated terminal windows and window-level visibility.
- **Yazi** provides file navigation and file previews.
- **Desktop integrations** provide compositor-specific placement, keybindings,
  focus, animation, and optional window lifecycle behavior.

This project orchestrates these tools. It does not reimplement a fuzzy finder,
terminal emulator, file manager, or window manager.

## Architectural decisions

### 1. Persistent Explorer

Explorer is a long-lived Kitty + Yazi session.

- First invocation starts one Explorer instance.
- Toggle-off hides its Kitty OS window without terminating Kitty or Yazi.
- Toggle-on restores and focuses that same window.
- The current directory, selection, tabs, and Yazi process state survive hiding.
- Explicit quit, process failure, or system shutdown ends the session.
- Starting a second Explorer instance is prevented unless multi-instance support
  is deliberately added later.

The visibility operation must target the exact Kitty OS window owned by Explorer.
It must never use a broad process-name kill or affect the application launcher.

Kitty remote control is the first visibility backend candidate. Its
`resize-os-window` action documents `hide` and `show`; the implementation
must validate this on supported platforms and fail clearly if unavailable.
The control endpoint must be private to the managed instance and must not expose
unrestricted remote control to unrelated local processes.

### 2. Fresh application launcher

The application launcher is intentionally ephemeral.

- Toggle-on starts a dedicated Kitty window and a fresh fzf process.
- fzf cancellation closes the launcher.
- Selecting an application resolves and launches its desktop entry detached
  from the launcher terminal.
- The launcher exits after a selection.
- Toggle-off closes only the launcher instance.

No persistent fzf process or application state is required.

### 3. Optional desktop integrations

The core must not require Hyprland, `hyprctl`, or the user's Hyprland Lua
framework.

The default presentation backend uses Kitty's own managed-window capabilities
for the persistent Explorer lifecycle. A desktop adapter may add:

- global keybindings;
- floating-window rules and geometry;
- focus behavior and dimming;
- compositor-specific animations;
- special-workspace or scratchpad integration.

Hyprland is the first adapter. Its Lua module is loaded by the user's Hyprland
configuration, not by the core. Other desktop integrations can be added without
changing application discovery, fzf behavior, Yazi configuration, or file
openers.

### 4. One owner per responsibility

| Responsibility | Owner |
| --- | --- |
| Application discovery and desktop-entry parsing | Core |
| Fuzzy filtering and selection | fzf |
| Terminal rendering | Kitty |
| File navigation and preview | Yazi |
| File opener policy | Project-owned Yazi config |
| Explorer process/session lifecycle | Core supervisor |
| Kitty window hide/show | Kitty visibility backend |
| Float, position, focus, dimming, animations | Desktop adapter |
| User preferences | Project config |

Window geometry must have one source of truth per backend. The Hyprland adapter
owns Hyprland geometry; scripts must not also resize or center the same window.

## Runtime model

### Application launcher

```text
toggle request
  ├─ launcher exists -> close that launcher instance
  └─ no launcher
       -> start dedicated Kitty window
       -> run application discovery
       -> feed entries to fzf
       -> cancel: exit
       -> accept: launch desktop entry detached, then exit
```

### Explorer

```text
toggle request
  ├─ no Explorer session
  │    -> create private control endpoint
  │    -> start dedicated Kitty window
  │    -> start Yazi with project-owned config
  │    -> record exact Kitty OS-window identity
  ├─ Explorer visible
  │    -> hide that exact Kitty OS window
  └─ Explorer hidden
       -> show and focus that exact Kitty OS window
```

The supervisor must distinguish these states:

- **STOPPED**: no Explorer process or window exists.
- **STARTING**: Kitty is being created and its identity is not yet confirmed.
- **VISIBLE**: the managed window is shown.
- **HIDDEN**: the managed window is hidden; Kitty and Yazi remain alive.
- **STOPPING**: explicit quit or shutdown is in progress.
- **FAILED**: startup or control failed; stale state is cleaned safely.

State must be derived from the managed process/window and its private control
endpoint, not from a stale PID file alone. Any persisted identity is advisory
and must be validated before use.

## File-opening contract

Yazi owns navigation. Project-owned Yazi configuration defines openers:

- directories: Yazi's native navigation;
- text and source: Neovim in the same Kitty window, blocking until it exits;
- PDF, HTML, and SVG: configured browser command, blocking until the selected
  browser window closes where the platform adapter can identify it safely;
- images: Kitty image display in the same terminal, then return to Yazi;
- other files: Yazi defaults or user-configured openers.

Editor, browser, and image-viewer commands must be configurable. Zen Browser is
a personal default, not a hardcoded product dependency.

The Yazi configuration directory is private to this project and selected with
`YAZI_CONFIG_HOME`. It must never overwrite or symlink over a user's global
`~/.config/yazi` configuration.

## Configuration model

- Ship sensible defaults inside the project.
- Read user overrides from an XDG-aware project config directory.
- Resolve the project installation directory independently from the user's
  config directory.
- Do not require installation under `~/.config/launcher`.
- Keep secrets, runtime sockets, PID metadata, and logs outside the source tree.
- Validate configuration and dependencies before launching a component.
- A missing optional desktop adapter must not prevent terminal-mode use.

Configuration should cover at least:

- terminal command and per-component window settings;
- editor, browser, and image viewer;
- application search directories and visibility policy;
- fzf appearance and behavior;
- Yazi config location and opener behavior;
- optional desktop adapter and keybindings.

## Proposed repository layout

This is the target standalone repository layout. It is a design boundary, not
a requirement to create one file per tiny function.

```text
launcher/
├── README.md
├── LICENSE
├── install.sh
├── config.example.toml
├── src/
│   ├── launcher.sh
│   ├── explorer.sh
│   ├── applications.sh
│   ├── desktop-entry.sh
│   ├── lifecycle.sh
│   ├── config.sh
│   └── common.sh
├── backends/
│   ├── kitty/
│   │   ├── launch.sh
│   │   └── visibility.sh
│   └── yazi/
│       └── config/
│           ├── yazi.toml
│           ├── keymap.toml
│           ├── theme.toml
│           └── scripts/
├── integrations/
│   └── hyprland/
│       ├── init.lua
│       ├── keybinds.lua
│       └── window-rules.lua
├── tests/
│   ├── application-discovery/
│   ├── config/
│   └── lifecycle/
└── docs/
    ├── architecture.md
    ├── configuration.md
    └── integrations.md
```

## Module boundaries

- `applications.sh`: discover candidate desktop entries and emit structured
  records; it does not invoke fzf or launch applications.
- `desktop-entry.sh`: parse and validate a desktop entry, including its
  visibility and execution semantics.
- `launcher.sh`: compose discovery, fzf, and detached execution.
- `explorer.sh`: start Yazi with the isolated config and report its managed
  session identity.
- `lifecycle.sh`: start, inspect, hide, show, focus, stop, and recover managed
  component instances.
- `config.sh`: XDG paths, defaults, overrides, and validation.
- `backends/kitty`: Kitty-specific window creation and remote-control behavior.
- `integrations/hyprland`: only Hyprland-specific bindings and presentation.

Do not split code further until a module has a distinct responsibility or
independent test value.

## Reliability and security requirements

- Quote paths and arguments; never evaluate desktop-entry `Exec` strings as
  shell source.
- Use a standards-aware desktop-entry parser or a deliberately constrained,
  tested parser. Handle field codes, quoting, localized names, hidden entries,
  and `TryExec` correctly.
- Use private runtime directories and restrictive permissions for sockets and
  state files.
- Do not enable unrestricted Kitty remote control globally. Scope control to
  the managed instance and its private endpoint.
- Identify windows by an exact instance identity, never by broad title/class
  matches when more than one instance could exist.
- Clean up stale sockets and metadata without killing unrelated processes.
- Handle duplicate toggle requests and startup races.
- Keep logs and errors useful without leaving a terminal stuck open.

## Testing strategy

Tests must not require a live Hyprland session for core behavior.

- Unit tests for desktop-entry parsing and filtering.
- Config tests for defaults, overrides, invalid values, and XDG paths.
- Lifecycle tests with mocked Kitty/Yazi commands and fake process state.
- Integration tests for Kitty remote-control hide/show.
- Optional Hyprland smoke tests for rules, focus, and keybindings.
- Shell syntax checks and static analysis in CI.

A release is not considered ready until the persistent Explorer can be hidden,
restored with its Yazi state intact, and explicitly quit without leaving stale
processes or affecting the fzf launcher.

## Implementation order

1. Extract and test application discovery and desktop-entry handling.
2. Introduce configuration and XDG path resolution.
3. Build a reliable Kitty session manager and verify hide/show behavior.
4. Move Explorer to the persistent lifecycle.
5. Separate Yazi opener configuration from personal application choices.
6. Implement the Hyprland adapter without core dependencies on it.
7. Add tests, installation/uninstallation, documentation, and CI.
8. Only then finalize the visual design and publish the standalone repository.

## Explicit non-goals for the first release

- Replacing fzf, Kitty, or Yazi.
- Building a custom GUI or file manager.
- A plugin marketplace or arbitrary plugin runtime.
- Supporting every compositor immediately.
- Managing unrelated user applications or global terminal configuration.
