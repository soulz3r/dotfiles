# Launcher Architecture

Status: implementation architecture for the dotfiles-hosted project.

The implementation lives at `config/launcher/` in `soulz3r/dotfiles`.

## Product definition

A terminal-first application launcher and file Explorer assembled from fzf, Kitty,
Yazi, and optional desktop integrations. The project orchestrates these tools;
it does not replace them.

## Architectural decisions

### One persistent Kitty session

The application launcher and Explorer share exactly one managed Kitty OS
window and one private remote-control Unix socket.

- The first toggle starts Kitty with the application launcher tab.
- The app launcher is a persistent fzf loop.
- Enter launches the selected desktop-file ID asynchronously through
  `gtk-launch`, hides the launcher window, and returns to fzf.
- Shift+Enter is intercepted by a Kitty mapping, not fzf. Kitty runs the
  popup handoff helper, which creates a one-shot marker and sends an ordinary
  Enter to the focused fzf window through the managed session socket. The
  launcher consumes the marker after fzf returns and routes that selection to
  the Hyprland popup adapter. This avoids depending on terminal support for
  modified Enter keys in fzf.
- Zen is launched with `--private-window`; Nautilus is launched with
  `--new-window`. Other desktop entries use `gtk-launch`.
- The popup adapter snapshots existing Hyprland client addresses, waits for
  the newly-created client, and explicitly focuses, floats, resizes, and centers
  that client. This is necessary for applications that forward launch requests
  to an already-running process, where process-based exec rules may not match
  the new window.
- The Explorer is created as a separate Kitty tab in that same OS window.
- Kitty's `--focus-existing=@title` prevents duplicate Explorer tabs.
- Switching interfaces focuses the requested tab without closing the other.
- Toggling the currently visible interface hides the OS window only if its
  requested tab still exists.
- Toggling either interface while hidden shows the OS window and focuses the
  requested tab.
- Pressing `q` in Yazi closes only its tab. The next Explorer toggle checks
  Kitty's live tab inventory and recreates the tab if needed.
- Closing the managed Kitty OS window ends the session.

The controller serializes requests with `flock`. Kitty remote control is
enabled only on the managed instance with `allow_remote_control=socket-only`.
The state file under `$XDG_RUNTIME_DIR/launcher/session.state` records the
last requested interface and visibility; Kitty's live tab list is authoritative
for whether the requested tab exists. Kitty startup output is retained in
`$XDG_STATE_HOME/launcher/kitty-session.log` to make session startup failures
visible rather than silently discarding them.

### Optional desktop integrations

Core entrypoints do not call `hyprctl` or depend on Hyprland's Lua API. Kitty
provides the terminal/session lifecycle. The Hyprland adapter owns keybindings,
floating geometry, focus, dimming, and the Zen private-window opener. The
application popup helper is used only for the Kitty Shift+Enter handoff.

### Responsibility ownership

| Responsibility | Owner |
| --- | --- |
| Desktop-entry discovery and filtering | `lib/applications.sh`, `lib/desktop-entry.sh` |
| Fuzzy selection and persistent loop | `bin/launcher`, fzf |
| Normal application launch | `gtk-launch` |
| Popup application launch | `integrations/hyprland/open-app-popup.sh` |
| Popup key detection and handoff | Kitty mapping, `integrations/hyprland/select-popup.sh` |
| Single terminal OS window and tabs | Kitty |
| Lifecycle, visibility, active interface | `bin/launcherctl` |
| File navigation | Yazi |
| File opener policy | Project-owned Yazi config |
| Geometry, keybindings, focus | Hyprland adapter |
| Runtime sockets, locks, state | `$XDG_RUNTIME_DIR/launcher` |

## Runtime state model

The controller tracks the last requested interface (`apps` or `explorer`)
and whether the shared OS window is visible. Toggle requests are serialized by
a single lock. The state file is not proof that a tab exists: before toggling,
the controller queries Kitty's remote-control `ls` output and checks the
requested fixed tab title with `jq`.

The application tab is created at session startup and given the fixed tab title
`Launcher`. The Explorer tab uses the fixed title `Yazi`.

The popup marker is one-shot state under `$XDG_RUNTIME_DIR/launcher`. The
launcher clears stale state before each fzf invocation, consumes the marker
after an accepted selection, and removes it after cancellation. Normal Enter
therefore remains independent of popup behavior.

## File-opening contract

Yazi owns navigation and uses this project's private configuration:

- directories: Yazi navigation;
- text/source: Neovim in the same Kitty terminal, blocking until exit;
- PDF/HTML/SVG: optional Zen private-window opener;
- images: Kitty `icat` in the same terminal;
- other files: Yazi defaults.

The Zen-specific popup is an integration, not a core requirement. Its private
window is requested by Zen's own command-line option; the shared popup helper
applies geometry to the newly-created Hyprland client.

## Repository layout

```
config/launcher/
├── README.md
├── ARCHITECTURE.md
├── bin/                 # public entrypoints and session controller
├── lib/                 # discovery, parsing, shared runtime helpers
├── config/fzf/          # launcher-only fzf theme
├── yazi/                # isolated Yazi config
├── integrations/
│   └── hyprland/        # compositor-specific behavior
└── tests/               # core tests, no live compositor required
```

## Reliability and security

- Never evaluate desktop-entry `Exec` values as shell source. Launch normal
  applications by desktop-file ID through `gtk-launch`.
- Respect XDG application directory precedence. A user Hidden entry masks
  the same system desktop ID.
- Filter `Type`, `Hidden`, `NoDisplay`, `TryExec`, `OnlyShowIn`, and
  `NotShowIn`.
- Quote paths and arguments.
- Keep sockets, locks, state, and logs outside the repo.
- Use a private runtime directory and socket-only Kitty remote control.
- Serialize all interface toggles through one controller and one lock.
- Never kill processes by broad name or match unrelated Kitty windows.
- Keep compositor-specific commands inside the matching adapter.

## Tests and manual validation

Automated tests cover shell syntax, desktop-entry discovery and locale
fallback, fzf cancellation, popup command construction, and mocked
session-controller tab recovery. Popup tests verify Zen's private-window flag,
Nautilus's new-window flag, and geometry being applied to the newly-created
client. Handoff tests verify marker creation, socket send, and cleanup on
failure. They do not require a running compositor. Manual validation should
still verify the actual Kitty OS window, focus, hide/show, popup geometry, and
Yazi recreation together.

## Non-goals

Replacing fzf, Kitty, or Yazi; building a custom GUI/file manager; a plugin
marketplace; supporting every compositor immediately; managing unrelated
applications or processes.
