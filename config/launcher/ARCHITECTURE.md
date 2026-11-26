# Launcher Architecture

Status: implementation architecture for the dotfiles-hosted project.

The implementation lives at `config/launcher/` in `soulz3r/dotfiles`.

## Product definition

A terminal-first desktop launcher and file Explorer assembled from fzf, Kitty,
Yazi, and optional desktop integrations. The project orchestrates these tools;
it does not replace them.

## Architectural decisions

### One persistent Kitty session

The application launcher and Explorer share exactly one managed Kitty OS
window and one private remote-control Unix socket.

- The first toggle starts Kitty with the application launcher tab.
- The app launcher is a persistent fzf loop. Enter launches the selected
  desktop-file ID asynchronously through `gtk-launch`, then returns to fzf.
- The Explorer is created as a separate Kitty tab in that same OS window.
- Kitty's `--focus-existing=@title` prevents duplicate Explorer tabs.
- Switching interfaces focuses the requested tab without closing the other.
- Toggling the currently visible interface hides the OS window.
- Toggling either interface while hidden shows the OS window and focuses the
  requested tab.
- Pressing `q` in Yazi closes only its tab. The next Explorer toggle creates
  a new Yazi tab while preserving the app launcher tab.
- Closing the managed Kitty OS window ends the session.

The controller owns visibility and active-interface state. Requests are
serialized with `flock`; state is stored under
`$XDG_RUNTIME_DIR/launcher/session.state`. A socket is live only when Kitty
remote control responds. Stale socket paths are removed only after that probe
fails.

Remote control is enabled only for the managed Kitty process with
`allow_remote_control=socket-only`. No global Kitty configuration is changed.

### Optional desktop integrations

Core entrypoints do not call `hyprctl` or depend on Hyprland's Lua API. Kitty
provides the terminal/session lifecycle. The Hyprland adapter owns keybindings,
floating geometry, focus, dimming, and the Zen private-window opener.

### Responsibility ownership

| Responsibility | Owner |
| --- | --- |
| Desktop-entry discovery and filtering | `lib/applications.sh`, `lib/desktop-entry.sh` |
| Fuzzy selection and persistent loop | `bin/launcher`, fzf |
| Application launch | `gtk-launch` |
| Single terminal OS window and tabs | Kitty |
| Lifecycle, visibility, active interface | `bin/launcherctl` |
| File navigation | Yazi |
| File opener policy | Project-owned Yazi config |
| Geometry, keybindings, focus | Hyprland adapter |
| Runtime sockets, locks, state | `$XDG_RUNTIME_DIR/launcher` |
| User data and logs | XDG data/state directories |

## Runtime state model

The controller tracks the last selected interface (`apps` or `explorer`) and
whether the shared OS window is visible. Toggle requests are serialized by a
single lock. Kitty's remote-control response is authoritative for whether the
session exists; the state file only records the controller's last visibility
and interface choice.

The Explorer tab is addressed by its fixed tab title. Kitty's
`--focus-existing=@title` focuses it if present and creates it if absent.
The application tab is created at session startup and given a fixed title.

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
├── bin/                 # public entrypoints and session controller
├── lib/                 # discovery, parsing, shared runtime helpers
├── config/fzf/          # launcher-only fzf theme
├── yazi/                # isolated Yazi config and scripts
├── integrations/
│   └── hyprland/        # compositor-specific behavior
└── tests/               # core tests, no live compositor required
```

## Reliability and security

- Never evaluate desktop-entry `Exec` values as shell source. Launch by
  desktop-file ID through `gtk-launch`.
- Respect XDG application directory precedence. A user Hidden entry masks the
  same system desktop ID.
- Filter `Type`, `Hidden`, `NoDisplay`, `TryExec`, `OnlyShowIn`, and
  `NotShowIn`.
- Quote paths and arguments.
- Keep sockets, locks, state, logs, and browser profile data outside the repo.
- Use a private runtime directory and socket-only Kitty remote control.
- Serialize all interface toggles through one controller and one lock.
- Never kill processes by broad name or match unrelated Kitty windows.
- Keep compositor-specific commands inside the matching adapter.

## Tests and manual validation

Automated tests cover shell syntax and desktop-entry discovery/filtering
without requiring a compositor. Manual tests must verify that the same Kitty
OS window and socket survive app selection, tab switching, hide/show, and
Yazi exit/recreation.

## Non-goals

Replacing fzf, Kitty, or Yazi; building a custom GUI/file manager; a plugin
marketplace; supporting every compositor immediately; managing unrelated
applications or global terminal configuration.
