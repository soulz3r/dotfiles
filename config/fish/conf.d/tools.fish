# Set XDG and common environment in every Fish session, including scripts.
if not set -q XDG_CONFIG_HOME; or not string match -rq '^/' -- "$XDG_CONFIG_HOME"
    set -gx XDG_CONFIG_HOME "$HOME/.config"
end
set -l __dotfiles_tools "$XDG_CONFIG_HOME/dotfiles/tools"

if test -r "$__dotfiles_tools/environment/fish.fish"
    source "$__dotfiles_tools/environment/fish.fish"
end

if status is-interactive
    # Load tool-owned Fish adapters. Environment was already loaded above.
    if test -d "$__dotfiles_tools"
        for file in "$__dotfiles_tools"/*/fish*.fish
            if test "$file" = "$__dotfiles_tools/environment/fish.fish"
                continue
            end
            if test -f "$file"
                source "$file"
            end
        end
    end

    # Fish-only workflows stay local to Fish: navigation, menus, search, etc.
    for file in "$__fish_config_dir"/tools/*.fish
        if test -f "$file"
            source "$file"
        end
    end
end

set -e __dotfiles_tools
