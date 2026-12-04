# Keep Fish environment setup in the shared tool tree.
set -l __dotfiles_environment "$HOME/.config/dotfiles/tools/environment/fish.fish"
if test -r "$__dotfiles_environment"
    source "$__dotfiles_environment"
end
set -e __dotfiles_environment
