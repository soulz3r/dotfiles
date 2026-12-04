# BEGIN dotfiles: Zsh XDG config
# Set ZDOTDIR before Zsh searches for user startup files on FreeBSD, Arch,
# and Termux. The installer appends this block to the platform's zshenv.
[[ "${XDG_CONFIG_HOME:-}" == /* ]] || export XDG_CONFIG_HOME="$HOME/.config"
if [ -f "$XDG_CONFIG_HOME/zsh/.zshrc" ]; then
    export ZDOTDIR="$XDG_CONFIG_HOME/zsh"
fi
# END dotfiles: Zsh XDG config
