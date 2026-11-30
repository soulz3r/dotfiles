if status is-interactive
    # Tool modules are kept separate so each tool owns its abbreviations.
    # Keep the config path quoted separately from the glob so Fish expands it
    # reliably, including when the config directory contains spaces.
    for file in "$__fish_config_dir"/tools/*.fish
        if test -f "$file"
            source "$file"
        end
    end
end
