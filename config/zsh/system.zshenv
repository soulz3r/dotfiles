# BEGIN dotfiles: Zsh XDG config
# Set ZDOTDIR before Zsh searches for any user startup files.
# Only affect accounts with a managed XDG Zsh configuration.
if [ -f "$HOME/.config/zsh/.zshrc" ]; then
    export ZDOTDIR="$HOME/.config/zsh"
fi
# END dotfiles: Zsh XDG config
