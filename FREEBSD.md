# FreeBSD setup

The installer supports FreeBSD amd64 with the native `pkg` package manager.

## Requirements

- FreeBSD 15.x amd64 (the package names are also intended to work on FreeBSD 14.x amd64)
- Network access to the configured FreeBSD package repository
- Bash and Git for the initial clone
- `doas` or `sudo` for package installation, or run the installer as root

## Install

Bootstrap the two tools needed to clone and run the installer. Use your configured
privilege tool, or run these commands from a root shell:

```sh
doas pkg install -y git bash
git clone --branch beta https://github.com/soulz3r/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
bash ./install
```

The default run installs the FreeBSD package manifest, downloads the official FreeBSD
amd64 Oh My Posh binary when missing, installs the checksum-verified Maple Mono NF CN
v7.9 hinted font into the user's font directory, and links supported dotfiles. It does
not install or reconfigure a desktop environment.

To install packages only:

```sh
bash ./install i
```

To link configurations only:

```sh
bash ./install l
```

## Installed configuration

The FreeBSD profile links the shared Bash modules, Zsh, Fish, Git, Neovim, Kitty,
Oh My Posh, standalone Vim, Fastfetch, bat theme, Fontconfig, and Codex configuration.
Bash and Zsh reuse the same aliases and functions through `~/.config/bash`; shell-specific
initialization remains conditional inside the shared modules.

LLVM 19 is installed with its tools under `/usr/local/llvm19/bin`, which the Zsh
configuration adds to PATH.

The installer checks existing configuration destinations and asks before replacing
unmanaged files or directories. It is safe to run again after successful installation.

## Deliberately left to the user

The installer does not change the login shell, enable system services, configure audio,
install or configure XFCE, load kernel modules, or change system startup settings.
Those choices depend on the machine and should remain explicit.
