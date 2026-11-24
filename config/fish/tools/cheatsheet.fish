# Searchable reference for the current Fish session.
# Use Fish's own abbreviation output and a small explicit list of this
# configuration's public functions. Never scrape every loaded Fish function:
# sourced plugins and Fish internals are not user commands.

function __fish_cheatsheet_clean --argument-names value
    set -l value (string replace -a "\t" ' ' -- "$value" | string collect)
    set value (string replace -a "\r" ' ' -- "$value" | string collect)
    set value (string replace -a "\n" ' ' -- "$value" | string collect)
    printf '%s' "$value"
end

function __fish_cheatsheet_add --argument-names category name summary details
    set -l category (__fish_cheatsheet_clean "$category")
    set -l name (__fish_cheatsheet_clean "$name")
    set -l summary (__fish_cheatsheet_clean "$summary")
    # FZF entries are newline-delimited. Base64 keeps multiline source intact
    # without breaking the record or the TSV columns.
    set -l search_details (__fish_cheatsheet_clean "$details")
    set -l details (printf '%s' "$details" | command base64 | command tr -d '\n')
    printf '%s\t%s\t%s\t%s\t%s\n' "$category" "$name" "$summary" "$details" "$search_details"
end

function __fish_cheatsheet_entries --description "Build searchable entries from the active Fish session"
    # Fish emits complete, importable definitions. Keep each line intact rather
    # than trying to parse quoted expansions into a second, lossy representation.
    for definition in (abbr --show)
        set -l match (string match -r -- '^abbr .* -- ([^[:space:]]+)' "$definition")
        set -l name "$definition"
        if test (count $match) -ge 2
            set name "$match[2]"
        end
        __fish_cheatsheet_add ABBR "$name" "Fish abbreviation definition" "$definition"
    end

    # Explicit public-function inventory. Add new public functions here when
    # adding them to a module; private helpers and third-party functions stay out.
    set -l public_functions mkcd croot dispatch mt1arg center horizontal_rule \
        fmenu fcd cproj fopen tfiles frg fkill fbr fbd fshow fish_splash fish_cheatsheet \
        tclip tpaste topen turl tshare ttoast tnotify tvibrate tawake tasleep \
        tbattery twifi tspeak tvolume tbrightness ttorch tdownload tmedia tstorage tinfo tapi

    for name in $public_functions
        if not functions -q "$name"
            continue
        end
        set -l metadata (functions --details --verbose "$name")
        set -l summary "$metadata[5]"
        if test -z "$summary"; or test "$summary" = "n/a"
            set summary "User-defined Fish function"
        end
        set -l category FUNCTION
        if string match -q 'Alias for *' -- "$summary"
            set category ALIAS
        end
        set -l definition (functions --no-details "$name" | string collect)
        __fish_cheatsheet_add "$category" "$name" "$summary" "$definition"
    end

    # Fish aliases are implemented as wrapper functions. Identify only those
    # whose own description explicitly marks them as aliases; this avoids
    # accidentally listing every sourced Fish/FZF helper.
    for name in (functions --names)
        if string match -q '__fish_cheatsheet_*' -- "$name"
            continue
        end
        set -l metadata (functions --details --verbose "$name")
        set -l summary (string join ' ' -- $metadata)
        set -l definition (functions --no-details "$name" | string collect)
        # Fish aliases are generated wrapper functions. Their source includes
        # --wraps and an "Alias for" description; inspect the full declaration
        # instead of depending on a version-specific metadata line number.
        if string match -q '*Alias for*' -- "$definition"; or string match -q '*--wraps=*' -- "$definition"
            __fish_cheatsheet_add ALIAS "$name" "$summary" "$definition"
        end
    end

    # Fish exposes user-defined bindings separately from its large default map.
    for mode in (bind --list-modes)
        for binding in (bind --user --mode "$mode")
            __fish_cheatsheet_add KEYBIND "$mode: $binding" "Custom key binding in $mode mode" "$binding"
        end
    end

    # Deliberate allowlist: useful settings only, never dump arbitrary env vars.
    set -l settings EDITOR VISUAL PAGER MANPAGER PROJECTS_DIR \
        FZF_DEFAULT_OPTS FZF_DEFAULT_COMMAND FZF_CTRL_T_COMMAND FZF_ALT_C_COMMAND \
        FZF_CTRL_T_OPTS FZF_ALT_C_OPTS fish_key_bindings

    for name in $settings
        set -l description "Current value in this Fish session"
        switch "$name"
            case EDITOR VISUAL
                set description "Editor used for interactive editing"
            case PROJECTS_DIR
                set description "Root directory used by cproj"
            case FZF_DEFAULT_OPTS FZF_DEFAULT_COMMAND FZF_CTRL_T_COMMAND FZF_ALT_C_COMMAND FZF_CTRL_T_OPTS FZF_ALT_C_OPTS
                set description "FZF defaults and picker configuration"
            case fish_key_bindings
                set description "Active Fish key-binding configuration"
        end
        if set -q "$name"
            set -l value (string join ' ' -- $$name)
            if test -z "$value"
                set value "(empty)"
            end
        else
            set value "(unset)"
        end
        __fish_cheatsheet_add SETTING "$name" "$description" "$value"
    end

    for dependency in fzf fd rg bat batcat lsd eza nvim git zoxide cargo yap oh-my-posh \
            termux-clipboard-set termux-clipboard-get termux-notification termux-open termux-share
        set -l purpose "Optional executable used by this configuration"
        switch "$dependency"
            case fzf
                set purpose "Fuzzy finder used by menus, search, and navigation"
            case fd
                set purpose "Fast file and directory discovery"
            case rg
                set purpose "Fast project content and file search"
            case bat batcat
                set purpose "Syntax-highlighted file previews"
            case eza lsd
                set purpose "Enhanced directory listings and previews"
            case nvim
                set purpose "Editor used by file and search pickers"
            case git
                set purpose "Version control and interactive Git tools"
            case zoxide
                set purpose "Directory ranking and smart navigation"
            case oh-my-posh
                set purpose "Prompt rendering"
            case 'termux-*'
                set purpose "Optional Android integration command"
        end
        if command -q "$dependency"
            __fish_cheatsheet_add DEPENDENCY "$dependency" "Installed" "$purpose"
        else
            __fish_cheatsheet_add DEPENDENCY "$dependency" "Not installed" "$purpose"
        end
    end
end

function fish_cheatsheet --description "Search Fish abbreviations, aliases, functions, keybindings, settings, and tools"
    if not command -q fzf
        printf "fish_cheatsheet: install fzf to use the interactive cheatsheet\n" >&2
        return 127
    end

    set -l entries (__fish_cheatsheet_entries)
    if test (count $entries) -eq 0
        printf "fish_cheatsheet: no reference entries found\n" >&2
        return 1
    end

    set -l preview_window right,55%,border-left
    if set -q TERMUX_VERSION; or string match -q '*com.termux/files/usr' -- "$PREFIX"
        set preview_window down,45%,border-top
    end
    set -l preview_file (string escape --style=script "$__fish_config_dir/tools/cheatsheet-preview.awk")

    set -l selected (printf '%s\n' $entries | command fzf \
        --delimiter='\t' \
        --with-nth=1..3 \
        --nth=1,2,3,5 \
        --header='Fish reference  •  Search names and descriptions  •  Esc: close' \
        --prompt='cheatsheet > ' \
        --height=85% \
        --layout=reverse \
        --border=rounded \
        --preview-window="$preview_window" \
        --preview="printf '%s\\n' {} | awk -F '\\t' -f $preview_file; printf '%s\\n' {} | cut -f4 | base64 -d")
    or return
end
