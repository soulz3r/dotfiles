if status is-interactive
    # Load the central tool adapters first. Every tool owns its own Fish module.
    set -q XDG_CONFIG_HOME; or set -gx XDG_CONFIG_HOME "$HOME/.config"
    set -l __dotfiles_tools "$XDG_CONFIG_HOME/dotfiles/tools"
    if test -d "$__dotfiles_tools"
        for file in "$__dotfiles_tools"/*/fish*.fish
            if test -f "$file"
                source "$file"
            end
        end
    end
    set -e __dotfiles_tools

    # Fish-only workflows stay local to Fish: navigation, menus, search, etc.
    for file in "$__fish_config_dir"/tools/*.fish
        if test -f "$file"
            source "$file"
        end
    end
end
