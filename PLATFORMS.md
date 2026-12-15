# Platform support and validation

This repository has three supported Unix-like targets. Support means the
installer has an explicit package manifest and configuration-linking profile;
it does not mean every application is available on every operating system.

## Feature matrix

| Feature | Arch Linux | FreeBSD 15.x amd64 | Termux |
| --- | --- | --- | --- |
| Bash, Zsh, Fish | Yes | Yes | Yes (Zsh default) |
| Deja Zsh suggestions | Built from source with Go/CGO | Built from source with Go/CGO | Built from source with Go/CGO |
| Shared CLI tool adapters | Yes | Yes | Yes |
| Git, fzf, ripgrep, fd, bat, lsd | Yes | Yes, subject to repository package availability | Yes, subject to the active Termux repository |
| tmux | Yes | Yes | Yes |
| Neovim | Yes, with Lazy.nvim sync | Yes | Yes, Termux profile |
| Standalone Vim config | Yes | Yes | Skipped when Vim is absent |
| Clang/LLVM toolchain | Arch packages | LLVM 19 package | Termux packages |
| i3 desktop profile | Selectable | Yes (default) | No |
| Hyprland and Waybar desktop profile | Selectable (default) | No | No |
| Kitty terminal and config | Yes | Yes | No |
| Termux:API integration | No | No | Optional companion Android app |
| Native package manager | pacman + AUR helper | pkg | pkg |
| Installer package/link stages | Yes | Yes | Yes |

## Desktop selection\n\nArch desktop installs exactly one compositor package set. Hyprland is the default; choose i3 with `./install full --compositor i3 --yes`. Choose Hyprland explicitly with `--compositor hyprland`. The selected compositor also controls which desktop configuration targets are linked. FreeBSD desktop support remains X11/i3.\n\n## Package-manager behavior

- Arch uses `pacman` for official packages and `paru` for the AUR. Privileged
  pacman operations use the available `doas` or `sudo` helper.
- FreeBSD refreshes the configured `pkg` catalogue once and verifies that
  every requested package name exists in the configured repositories.
  It upgrades requested packages that are already installed, installs missing
  requested packages in one transaction, verifies each package against the
  installed database, and retries only packages that remain missing. Unavailable required packages or packages still missing after retry
  make the install stage fail. Dependency resolution is delegated to `pkg`;
  the installer does not parse or rewrite pkg's dependency plan. On AMD display
  hardware, it additionally detects the PCI graphics controller and installs
  `xf86-video-amdgpu` plus `gpu-firmware-kmod`; kernel module loading remains
  an explicit system-administration step.
- Deja is built from source at the pinned upstream release with Go and CGO on
  all three platforms. The installer requires a working C compiler for the
  SQLite driver, installs the binary into `~/.local/bin`, and imports the
  existing Zsh history. The upstream prebuilt release installer supports
  Linux and macOS only, so the dotfiles installer deliberately builds locally
  for FreeBSD and Android/Termux too.
- Termux uses its own `pkg` wrapper. It does not invoke pacman, AUR helpers,
  sudo, or desktop package setup. The linking stage selects Zsh as the login
  shell with Termux's user-level `chsh -s zsh` command. Package names still
  depend on the active Termux repository and device architecture; a failed
  package installation is reported as a failed stage.

The installer does not silently convert a failed package lookup or dependency
preflight into a successful installation. Its final report lists completed
and failed stages.

## XDG directory handling

The installer and shell entrypoints require XDG base-directory values to be
absolute paths. Empty or relative values fall back to the standard locations
under `$HOME` (`.config`, `.cache`, `.local/share`, and `.local/state`).
This validation happens before the shell startup files use the config path to
locate the shared tool adapters.

## Clipboard behavior

tmux's copy helper selects the first available provider in this order:

1. Termux: `termux-clipboard-set`.
2. Wayland: `wl-copy`.
3. X11: `xclip`.
4. X11 fallback: `xsel`.

If none exists, the selection remains available in tmux's own buffer; no
system clipboard is claimed. On Termux, install the separate Termux:API
Android companion app to enable Android clipboard commands. On FreeBSD, the
configured `xclip` package requires an X11 session for a desktop clipboard.
A text console has no system clipboard provider by default.

## Validation

GitHub Actions runs the repository's shell/configuration tests on Ubuntu and
runs the same checks inside a FreeBSD 15.x virtual machine. The workflow also
builds CLIAMP from its pinned upstream source on FreeBSD and synchronizes both
Neovim profiles, including loading the desktop Telescope native extension.
Termux-specific platform detection, package command selection, manifests, and configuration
assumptions are covered by tests on the Linux runner, but those tests are not a
substitute for running the installer on a physical Android device inside
Termux. A final device check is still required for Android package availability,
Termux:API permissions, and device-specific behavior.

Windows is intentionally unsupported. The installer does not implement Windows package installation or configuration linking.
