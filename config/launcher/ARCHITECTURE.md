# Launcher Architecture

Status: implementation architecture for the dotfiles-hosted project.

The implementation lives at `config/launcher/` in `soulz3r/dotfiles`.
A separate repository is a future extraction option, not a current target.

## Product definition

A terminal-first desktop launcher and file Explorer assembled from existing
tools: fzf for selection, Kitty for terminal windows and visibility, Yazi for
file navigation, and optional desktop integrations for compositor behavior.

The project orchestrates these tools; it does not replace them.

## Architectural decisions

### Persistent Explorer

Explorer is one long-lived Kitty + Yazi session.

- First toggle starts the session.
- Toggle while visible hides the exact Kitty OS window.
- Toggle while hidden restores that same window.
- Yazi stays alive while hidden, preserving directory, tabs, and selection.
- Pressing `q` in Yazi ends the session.
- A second instance is not started while the managed session is responsive.

A private Kitty remote-control Unix socket is used with
`resize-os-window --action=toggle-visibility`. Remote control is enabled only
for the managed Kitty process with `allow_remote_control=socket-only`; no
global Kitty setting is changed. Runtime state is under
`$XDG_RUNTIME_DIR/launcher`.

### Ephemeral application launcher

Each invocation starts a fresh Kitty + fzf session. Escape cancels; Enter
launches the selected desktop-file ID through `gtk-launch`; the Kitty window
closes when the launcher exits. Toggling an active launcher quits only the
Kitty process owning its private socket.

### Optional desktop integrations

Core entrypoints do not call `hyprctl` or depend on Hyprland's Lua API.
Kitty provides the baseline window lifecycle. The Hyprland adapter owns
keybindings, floating geometry, focus, dimming, and the Zen private-window
opener. Other environments can run entrypoints manually or add an adapter.

### Responsibility ownership

| Responsibility | Owner |
| --- | --- |
| Desktop-entry discovery and filtering | `lib/applications.sh`, `lib/desktop-entry.sh` |
| Fuzzy selection | fzf |
| Application launch | `gtk-launch` |
| Terminal windows and Explorer visibility | Kitty backend in `bin/toggle-*` |
| File navigation | Yazi |
| File opener policy | Project-owned Yazi config |
| Geometry, keybindings, focus | Desktop adapter |
| Runtime sockets and locks | `$XDG_RUNTIME_DIR/launcher` |
| User data and logs | XDG data/state directories |

One responsibility has one owner. Shell scripts do not resize or center windows
that are managed by compositor rules.

## Runtime state model

Explorer states: **STOPPED**, **STARTING**, **VISIBLE**, **HIDDEN**,
**STOPPING**, and **FAILED**.

Toggle requests are serialized with `flock`. A socket is live only when Kitty
remote control responds. A stale socket path is removed only after that probe
fails. PID files are not authoritative state.

The socket belongs to a dedicated Kitty process with one OS window, so the
visibility command cannot target unrelated Kitty windows. The runtime
directory is user-owned and mode 0700.

## File-opening contract

Yazi owns navigation and uses this project's private configuration:

- directories: Yazi navigation;
- text/source: Neovim in the same Kitty terminal, blocking until exit;
- PDF/HTML/SVG: optional Hyprland Zen private-window opener;
- images: Kitty `icat` in the same terminal;
- other files: Yazi defaults.

The Zen-specific popup is an integration, not a core requirement.

## Repository layout

```text
config/launcher/
├── README.md
├── ARCHITECTURE.md
├── bin/                 # public entrypoints and toggles
├── lib/                 # discovery, parsing, shared runtime helpers
├── config/fzf/          # launcher-only fzf theme
├── yazi/                # isolated Yazi config and scripts
├── integrations/
│   └── hyprland/        # compositor-specific behavior
└── tests/               # core tests, no live compositor required
```

Keep the structure responsibility-driven; do not split tiny helpers without a
distinct interface or independent test value.

## Reliability and security

- Never evaluate desktop-entry `Exec` values as shell source. Launch by
  desktop-file ID through `gtk-launch`.
- Respect XDG application directory precedence. A user Hidden entry masks the
  same system desktop ID.
- Filter `Type`, `Hidden`, `NoDisplay`, `TryExec`, `OnlyShowIn`, and
  `NotShowIn`.
- Quote paths and arguments.
- Keep sockets, locks, logs, and browser profile data outside the repository.
- Use a private runtime directory and socket-only Kitty remote control.
- Serialize toggles and validate sockets by contacting Kitty.
- Never kill processes by broad name or match unrelated Kitty windows.
- Keep compositor-specific commands inside the matching adapter.

## Tests and manual validation

Automated tests cover shell syntax, desktop-entry discovery/filtering, and XDG
precedence without requiring a compositor. Manual tests must verify persistent
hide/show preserves the same Yazi session, quitting cleans up the Kitty window
and socket, application cancellation/launch works, and Hyprland/Zen integration
behaves correctly.

## Implementation roadmap

1. Independent core entrypoints and shared runtime helpers.
2. Persistent Kitty/Yazi lifecycle and private remote control.
3. Separate discovery from fuzzy selection and execution.
4. Isolated fzf and Yazi configuration.
5. Hyprland-only behavior in the optional adapter.
6. Automated tests and manual integration documentation.
7. Visual refinement after lifecycle and error handling are stable.

## Non-goals

Replacing fzf, Kitty, or Yazi; building a custom GUI/file manager; a plugin
marketplace; supporting every compositor immediately; managing unrelated
applications or global terminal configuration.
