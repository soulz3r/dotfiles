# Launcher Architecture

The implementation lives in `config/launcher/` in
`soulz3r/dotfiles`. It is a Bash prototype for the standalone `szlaucher` C
project. This stage proves the product model, registry, and window lifecycle
before the implementation is ported to C.

## Product boundaries

The launcher has three permanent interfaces:

- Main Launcher: desktop application discovery and normal launching.
- Pop Launcher: GUI desktop application discovery and floating launching.
- Sessions: power/session actions with confirmation for destructive actions.

These share one persistent Kitty OS window and private socket, each in its own
persistent tab. Their fzf UI, theme, and lifecycle remain built-in. They are
not entries in the user application registry.

User-defined applications are separate. `config/apps.json` is the single
source of truth for identity, command arguments, optional key, terminal
hosting, window type/geometry, and toggle behavior.

## User application registry

Each application entry has:

- A stable lowercase ID and display name.
- An optional Hyprland keybinding.
- A command represented as an argv array, never shell source.
- A `terminal` flag selecting a dedicated Kitty host.
- A `toggleable` flag selecting managed special-workspace lifecycle.
- A window type: `float` or `normal`.
- Optional floating width/height (logical pixels or percentage) and centered
  placement.

`appctl validate` checks the registry before listing, binding, or launching.
Duplicate shortcuts and shortcuts reserved for existing Hyprland bindings
and permanent launcher interfaces are rejected. At most 90 toggleable profiles
are allowed, below Hyprland's 97-special-workspace limit. Supported path
placeholders are expanded as text inside argv elements.

`appctl bindings` exports validated shortcuts for the Hyprland Lua
integration. `appctl list` exports custom applications for both fzf modes.
The integration registers shortcuts at config load; no per-app Lua binding
or window rule is required.

## Window lifecycle

The custom application manager is `bin/appctl`.

For toggleable applications:

1. Each ID owns a special workspace named `szlauncher-ID`.
2. `appctl` inspects Hyprland's live client list for a window in that
   workspace.
3. If present, it invokes `togglespecialworkspace ID`. No process or window
   is recreated.
4. If absent, it resolves the argv array, optionally wraps it in Kitty,
   launches through `open-popup.sh`, waits for the new Hyprland client, and
   moves that exact client address into the special workspace.
5. Closing the window removes the managed client; the next shortcut launches
   a fresh instance.

The compositor owns visibility. There is no separate visibility marker,
per-app Kitty socket, or best-effort geometry restoration on every show.
This is the replacement for the old popup hide/show race. During the first
post-upgrade invocation, `appctl` also adopts a legacy `launcher-ID` Kitty
window. If it is hidden, its old private socket is used once to reveal it;
then the existing client is moved into the new special workspace without
restarting its process.

Non-toggleable applications launch on every invocation without a special
workspace. `normal` uses Hyprland tiling; `float` applies configured size
and centered placement.

The first version expects one top-level client window per app ID. Commands
must create a new Hyprland client; a command that only focuses an existing
window is not supported. A terminal application can contain multiple Kitty
tabs or panes inside its one managed OS window.

## Responsibility ownership

| Responsibility | Owner |
| --- | --- |
| Desktop-entry discovery and GUI filtering | `lib/applications.sh`, `lib/desktop-entry.sh` |
| Fuzzy selection and persistent loops | `bin/launcher`, fzf |
| Permanent launcher session | `bin/launcherctl` |
| Session actions and confirmation | `bin/sessions` |
| User app registry and validation | `config/apps.json`, `bin/appctl` |
| Custom app launch/toggle lifecycle | `bin/appctl` |
| Hyprland keybinding registration | `integrations/hyprland/init.lua` |
| New-client detection and geometry | `integrations/hyprland/open-popup.sh` |
| File navigation and opener policy | Yazi, `yazi/` |
| Runtime locks | `$XDG_RUNTIME_DIR/launcher` |

## Reliability and security

- Never evaluate desktop-entry `Exec` values as shell source.
- Keep custom commands as JSON argv arrays and quote arguments when crossing
  the Hyprland command boundary.
- Validate IDs before using them in workspace names or runtime paths.
- Reject duplicate and reserved keybindings.
- Keep runtime locks outside the repository with user-only permissions.
- Do not kill processes by broad name or match unrelated Kitty windows.
- Use Hyprland client addresses for post-map window operations.
- Use a per-app `flock` lock to prevent duplicate launches from rapid toggles.

## Tests and manual validation

Automated tests cover shell syntax, desktop-entry discovery, fzf cancellation,
Pop Launcher command construction, registry validation/exports,
special-workspace lifecycle with mocked Hyprland clients, percentage geometry,
normal-window launching, shared-session recovery, and Sessions confirmation.

Manual validation is still required in a live Hyprland session for actual
special-workspace visibility, geometry on scaled/rotated monitors, focus,
process preservation, and app-specific window creation. Mock tests cannot
prove compositor behavior.

## Non-goals

- Replacing fzf, Kitty, or Yazi.
- Building a custom GUI/file manager.
- Supporting every Wayland compositor.
- A plugin marketplace or arbitrary shell scripting language.
- Porting to C before the registry and lifecycle are stable.
