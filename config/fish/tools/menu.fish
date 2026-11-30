# Action palette. Define it regardless of startup dependencies; check them
# when invoked so installing FZF mid-session does not require a Fish restart.
function fmenu --description "Open the interactive shell action palette"
    if not command -q fzf
        printf "fmenu: install fzf to use the action palette\n" >&2
        return 127
    end

    set -l actions
    if functions -q fish_cheatsheet
        set -a actions "Browse shell cheatsheet|cheatsheet"
    end
    if functions -q fopen
        set -a actions "Browse files|files"
    end
    if functions -q frg
        set -a actions "Search project contents|search"
    end
    if functions -q fkill
        set -a actions "Inspect / stop a process|processes"
    end
    if functions -q cproj
        set -a actions "Open a project|projects"
    end
    if functions -q fcd
        set -a actions "Jump to a directory|directories"
    end
    if functions -q fbr
        set -a actions "Switch Git branch|branches"
    end
    if functions -q fshow
        set -a actions "Inspect recent commits|commits"
    end
    if functions -q tbattery
        set -a actions "Android battery status|battery"
    end
    if functions -q tpaste
        set -a actions "Paste Android clipboard|clipboard"
    end
    if functions -q fish_splash
        set -a actions "Play C color animation|splash"
    end

    if test (count $actions) -eq 0
        printf "fmenu: no available actions\n"
        return 1
    end

    set -l selected (printf "%s\n" $actions | command fzf \
        --delimiter='|' \
        --with-nth=1 \
        --prompt="actions > " \
        --height=65% \
        --layout=reverse \
        --no-multi)
    or return

    set -l fields (string split -m 1 '|' -- "$selected")
    set -l action "$fields[2]"

    switch "$action"
        case cheatsheet
            fish_cheatsheet
        case files
            fopen
        case search
            frg
        case processes
            fkill
        case projects
            cproj
        case directories
            fcd
        case branches
            fbr
        case commits
            fshow
        case battery
            tbattery
        case clipboard
            tpaste
        case splash
            fish_splash
        case '*'
            printf "fmenu: unknown action: %s\n" "$action" >&2
            return 1
    end
end
