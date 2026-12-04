# BEGIN dotfiles: Zsh XDG config
# FreeBSD's packaged Zsh reads its system startup files from /usr/local/etc.
# Set ZDOTDIR before Zsh searches for any user startup files.
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
if [ -f "$XDG_CONFIG_HOME/zsh/.zshrc" ]; then
    export ZDOTDIR="$XDG_CONFIG_HOME/zsh"
fi
# END dotfiles: Zsh XDG config
