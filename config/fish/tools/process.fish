# Safe interactive process picker. Never signal without confirmation.
function fkill --description "Inspect processes and send SIGTERM to a selected process"
    if not command -q fzf
        printf "fkill: fzf is not installed\n" >&2
        return 127
    end
    if not command -q ps
        printf "fkill: ps is not installed\n" >&2
        return 127
    end

    set -l processes (command ps -A -o pid=,args= 2>/dev/null | string trim)
    if test (count $processes) -eq 0
        printf "fkill: could not read the process list\n" >&2
        return 1
    end

    set -l preview_window right,50%,border-left
    if set -q TERMUX_VERSION; or string match -q '*com.termux/files/usr' -- "$PREFIX"
        set preview_window down,40%,border-top
    end

    set -l selected (printf "%s\n" $processes | command fzf \
        --prompt="process > " \
        --header="Select a process. Enter sends SIGTERM after confirmation." \
        --height=85% \
        --layout=reverse \
        --preview-window="$preview_window" \
        --preview="ps -p {1} -o pid,ppid,stat,args 2>/dev/null || ps -p {1}")
    or return

    # ps may pad PID columns with spaces. Trim first, then extract the number.
    set -l pid (string match -r '^[0-9]+' -- (string trim -- "$selected"))
    if not string match -rq '^[0-9]+$' -- "$pid"
        printf "fkill: could not read the selected PID\n" >&2
        return 1
    end

    if test "$pid" = "0"; or test "$pid" = "1"; or test "$pid" = "$fish_pid"
        printf "fkill: refusing to signal protected PID %s\n" "$pid" >&2
        return 1
    end

    read -l -P "Send SIGTERM to PID $pid? [y/N] " answer
    if test "$answer" != y; and test "$answer" != Y
        printf "Cancelled. Process left untouched.\n"
        return 0
    end

    command kill -TERM "$pid"
end
