# Launcher

A terminal-first application launcher assembled from fzf, Kitty, and Hyprland.
This Bash implementation is the working prototype for the future standalone
`szlaucher` C project. The current goal is to prove the configuration model
and window lifecycle before porting it.

## Permanent interfaces

These three interfaces are built into the launcher and are not configured in
`apps.json`:

- **Main Launcher**: discovers installed desktop applications and launches
  them normally, with `Terminal=true` entries hosted by Kitty.
- **Pop Launcher**: shows the same complete application list; GUI apps open
  in floating windows and `Terminal=true` apps open in floating Kitty windows.
- **Sessions**: Suspend, Exit Hyprland, Reboot, and Shutdown. Reboot and
  Shutdown require a second confirmation.

They share one persistent Kitty OS window, one private remote-control socket,
and separate persistent tabs. Their fzf interface, theme, keybindings, and
lifecycle remain independent of user-defined applications.

## User-defined applications

Custom applications live in `config/apps.json`. The registry controls their
commands, optional global shortcuts, terminal hosting, window type, size, and
toggle behavior. The six existing utilities (Herdr, BoxTube, Yazi, CLIamp,
Neovim, and btop) are now ordinary entries in this registry.

Example:

```json
{
  "version": 1,
  "applications": {
    "yazi": {
      "name": "Yazi",
      "key": "SUPER + E",
      "command": ["yazi", "$HOME"],
      "terminal": true,
      "toggleable": true,
      "window": {
        "type": "float",
        "width": "90%",
        "height": "85%",
        "position": "center"
      }
    },
    "firefox": {
      "name": "Firefox",
      "key": "SUPER + F",
      "command": ["firefox", "--new-window"],
      "terminal": false,
      "toggleable": false,
      "window": { "type": "normal" }
    }
  }
}
```

Each app has a stable lowercase ID. `command` is an argv array, not a shell
command string, so arguments remain separate and the configuration is never
evaluated as shell source.

| Property | Meaning |
| --- | --- |
| `name` | Display name in the launchers and keybinding description |
| `key` | Optional shortcut using Hyprland bind syntax |
| `command` | Executable and arguments as a JSON string array |
| `terminal` | Run the command inside a dedicated Kitty window |
| `toggleable` | Keep the app alive in its own named special workspace |
| `window.type` | `float` or `normal` |
| `window.width`, `window.height` | Logical dimensions as positive numbers or monitor percentages; floating only |
| `window.position` | Currently `center` for floating windows |

The command array supports `$HOME`, `$XDG_DATA_HOME`, and `$LAUNCHER_HOME`
placeholders. Hyprland supports up to 97 special workspaces; the registry
limits managed toggleable profiles to 90 to leave room for other scratchpads.

### Lifecycle

**Toggleable applications** use a dedicated Hyprland special workspace named
`szlauncher-APP_ID`:

1. First invocation launches the app and moves its new window into that
   special workspace.
2. Later invocations show or hide the workspace with
   `togglespecialworkspace`.
3. The process and window remain alive while hidden. They are not killed,
   recreated, or resized on every toggle.
4. If the app window is closed, the next invocation starts a fresh instance.

On upgrade, the first invocation also adopts an old `launcher-APP_ID` Kitty
popup. If it was hidden, the manager briefly shows it through its old private
socket, then moves the existing window into its special workspace. This keeps
an already-running Yazi/CLIamp/Neovim session instead of starting a duplicate.

Hyprland owns visibility. The manager does not keep a separate visibility
marker or use Kitty remote-control hide/show for these apps. Kitty is only the
terminal host when `terminal: true`.

**Non-toggleable applications** launch normally on each invocation. They are
not moved to a special workspace or tracked by the manager. A `normal` window
uses Hyprland's tiling behavior; a `float` window receives the configured
dimensions and centered placement.

A managed command must create a new Hyprland client window. Commands that
only focus an existing window without creating a new client are not supported
by this first version. Each app ID owns one top-level window; a terminal app
may still use multiple Kitty tabs and panes inside it.

### Adding an application

1. Add an entry to `config/apps.json`.
2. Choose `window.type` as `float` or `normal`.
3. Set `toggleable` according to whether its process should remain alive.
4. Add `key` if you want a global shortcut.
5. Validate with `bash ~/.config/launcher/bin/appctl validate`.
6. Reload Hyprland to register changed keybindings.

No new toggle script or Hyprland window rule is needed. Existing
`toggle-*` scripts remain as compatibility wrappers.

## Existing launcher behavior

- Tap `SUPER` to show/hide Main Launcher.
- `SUPER + SPACE` toggles Pop Launcher; when Pop Launcher is active, the same
  shortcut returns to Main Launcher.
- `SUPER + SHIFT + Q` toggles Sessions.
- Enter in Main Launcher launches desktop apps normally and hides the shared
  launcher window.
- Enter in Pop Launcher opens desktop apps as floating windows. Both
  interfaces remain alive for another selection.
- Custom registry entries appear in both interfaces with a `[custom]` label.
  Selecting one delegates to `appctl`.

Main Launcher and Pop Launcher use the same complete XDG desktop-entry
inventory. The `Terminal` key determines routing: Main Launcher opens terminal
entries in a new Kitty window; Pop Launcher opens them in a floating Kitty
window. GUI entries retain normal desktop launching or the existing floating
popup behavior. Terminal entry `Exec` arguments are passed to Kitty as argv,
not evaluated as shell source.

The existing XDG desktop-entry discovery remains unchanged: user/system
precedence, hidden overrides, localized names, `TryExec`, `OnlyShowIn`,
`NotShowIn`, `NoDisplay`, and desktop-entry visibility filtering.

## File opening

Yazi owns navigation and uses the private configuration in
`config/launcher/yazi/`:

- Directories: Yazi navigation.
- Text and source: Neovim in a floating Kitty window.
- PDF: Zen in a centered floating private window.
- Images: Kitty `icat` in a floating Kitty window.
- Other files: Yazi's normal opener behavior.

These file openers use `integrations/hyprland/open-popup.sh` independently of
the custom application registry.

## Configuration and runtime

- Kitty loads `~/.config/kitty/kitty.conf` first, then
  `config/launcher/kitty.conf` for launcher-only tab styling.
- fzf options and the Hackerman palette live in `config/fzf/theme.sh`.
- Yazi's private configuration and theme live in `config/launcher/yazi/`.
- User application registry: `config/apps.json`.
- Runtime locks: `$XDG_RUNTIME_DIR/launcher`.
- Logs: `$XDG_STATE_HOME/launcher` (or `~/.local/state`).

No global Kitty, fzf, or Yazi configuration is modified.

## Dependencies

Core: Bash 5, Kitty/Kitten, fzf, `flock` (util-linux), `jq`, Python 3, and
`gtk-launch` (GTK 3). The custom application manager additionally requires
Hyprland. Sessions actions use Hyprlock, `systemctl`, and `hyprctl`.

Run checks with:

```bash
bash config/launcher/tests/run.sh
```
