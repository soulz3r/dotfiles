# Fish

A modular Fish shell configuration shared by Arch Linux and Termux on Android.

## Structure

- `config.fish`: quiet, minimal entry point.
- `conf.d/`: startup configuration, loaded automatically by Fish.
- `tools/`: tool-specific abbreviations, functions, and optional integrations.
- Oh My Posh uses the shared Koda palette at `config/oh-my-posh/koda.toml`.
- `config/termux/termux.properties.example`: optional Termux cursor and display settings.

Git's actual user-level configuration lives separately in `config/git/` and is linked to `~/.config/git`. The Fish Git modules only provide shell abbreviations and interactive workflows.

## Everyday workflow

- Oh My Posh prompt uses the same Koda dark palette as Neovim: neutral gray path and Git text, Koda green success prompt, and Koda red failure prompt.
- Fish's standard Emacs-style key bindings, without a separate Vi mode.
- Native fzf Fish integration for history, file, and directory search, with a transparent-background green phosphor palette on desktop and Termux.
- Portrait-friendly fzf previews on Termux, with a bold green phosphor palette, amber emphasis, and no blue/cyan/magenta.
- zoxide-backed `cd`, plus `z` and interactive `zi`.
- Fuzzy navigation: `fcd`, `cproj`, `fopen`, `tfiles`, `frg`, `fkill`, `mkcd`, and `croot`.
- `rmdir` is an interactive abbreviation for `rm -rf`; the native `rmdir` executable remains available through `command rmdir`.
- `fopen [directory]` searches a chosen directory; `tfiles` is a shortcut to the same picker.
- `cproj` searches up to five directory levels below `$PROJECTS_DIR` (defaults to `~/projects`), preferring Git, CMake, Make, Cargo, Node, Python, Go, and Zig project markers.
- `frg` searches project contents, previews the matching file and line, then opens that line in Neovim.
- `fkill` previews running processes and asks before sending SIGTERM. It refuses to signal PID 1 or the current Fish process.
- Interactive Git tools: `fbr`, `fbd`, and `fshow`.
- `fmenu` is always defined and reports missing FZF when invoked; its actions reflect the functions available in the current session.
- `fish_cheatsheet` searches active abbreviations, aliases, public config functions, custom keybindings, selected settings, and optional dependencies. The preview shows the full definition or current value.
- Tool-aware abbreviations for lsd/eza, bat, fd, ripgrep, fzf, Neovim, Cargo, YAP, and Termux `pkg` / `apt` package management. The lsd/eza abbreviations prefer lsd, then eza; if neither is installed, Fish keeps its native `ls` and provides the `ll`, `la`, and `lla` shortcuts.

The fzf palette uses bold green for prompts, pointers, markers, and selected text; a dark green selection surface; and amber for matches. The palette is shared across desktop Fish and Termux rather than switching to a separate blue/teal theme.

Interactive workflow functions stay defined when optional tools are missing and report the missing dependency when invoked. Tool-backed abbreviations, native FZF key bindings, and Termux API wrappers are registered only when their executables are present at startup, so reload Fish after installing those tools to enable the integrations.

## Termux integration

When Fish detects Termux, `tools/termux.fish` exposes optional Android features:

| Function | Action |
| --- | --- |
| `tclip` / `tpaste` | Copy to and read from the Android clipboard |
| `topen` / `turl` | Open files and URLs with Android apps |
| `tshare` / `tdownload` | Share files or download through Android |
| `ttoast` / `tnotify` | Show a toast or Android notification |
| `tvibrate` | Trigger a validated haptic pulse |
| `tawake` / `tasleep` | Acquire and release the Termux wake lock |
| `tbattery` / `twifi` | Inspect battery and current Wi-Fi details |
| `tspeak` / `tmedia` | Use Android text-to-speech and media playback |
| `tvolume` / `tbrightness` / `ttorch` | Control device volume, brightness, and flashlight |
| `tstorage` | Set up shared-storage access |
| `tapi` / `tinfo` | Inspect available Termux integrations |

Brightness and vibration values are validated before calling Termux:API. The flashlight wrapper accepts only `on` or `off`.

A best-effort notification is launched in the background after a foreground command runs for at least 15 seconds. It reports only duration and exit status, never the command line or its arguments, and never delays the shell prompt if Android's notification service is slow or unavailable.

The Termux package installer includes the `termux-api` command-line package. Install the Android companion app separately from the same distribution source as Termux. For a manual package install:

```sh
pkg install termux-api
```

The Termux:API Android app must also be installed from the same distribution source as Termux. Individual functions are defined only when their corresponding command exists, so a partial API installation is safe.

### Fullscreen, margins, and cursor

Termux controls its display independently of Fish. To use immersive fullscreen (hiding Android's status and navigation bars where the Android version permits it), remove the terminal's internal edge padding, and use a consistent block cursor, merge the settings in `config/termux/termux.properties.example` into `~/.termux/termux.properties`, then run:

```sh
termux-reload-settings
```

The dotfiles installer links the shared Oh My Posh Koda theme on Arch and Termux. The Termux installer also links the Hackerman terminal palette to `~/.termux/colors.properties` and reloads Termux settings. The example enables `fullscreen = true`, sets both terminal margins to `0`, and configures a subtle cursor blink. Merge these values rather than replacing your existing `~/.termux/termux.properties`, so extra-key and keyboard settings are preserved. Android may still reserve system UI space depending on the device and OS version.

## Install

Run `./install l` from the repository root. The installer links Fish, Bash, Git, and Neovim on both supported platforms. Fish automatically loads `conf.d/*.fish`; the tool loader then sources `tools/*.fish`.

The configuration does not install packages, request Android permissions, or run device APIs during startup. Android actions are explicit except the long-command completion notification.

## Checks

From the repository root, run:

```sh
bash tests/check.sh
bash config/launcher/tests/run.sh
```

The repository check validates Bash and Fish syntax, platform package and
dotfile manifests, the Termux palette against the canonical Hackerman TOML,
and the Termux Fastfetch logo backend. GitHub Actions runs both check suites.
