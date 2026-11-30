function dispatch
    set -l required $argv[1]
    set -l manual $argv[2]
    set -l automatic $argv[3]
    set -l args $argv[4..]

    if test (count $args) -eq 0
        $automatic
    else if test (count $args) -ge $required
        $manual $args
    else
        $automatic
    end
end

function mt1arg
    set -l command_name $argv[1]
    set -l default_args $argv[2..3]
    set -l args $argv[4..]

    if test -z "$command_name"
        printf "mt1arg: missing command\n" >&2
        return 2
    end

    if test (count $args) -eq 0
        $command_name $default_args
    else
        $command_name $args
    end
end

function center
    set -l columns 80
    if isatty stdout
        set -l detected (command tput cols 2>/dev/null)
        if string match -rq '^[0-9]+$' -- "$detected"; and test "$detected" -gt 0
            set columns "$detected"
        end
    else if set -q COLUMNS; and string match -rq '^[0-9]+$' -- "$COLUMNS"
        set columns "$COLUMNS"
    end

    set -l lines
    set -l max_width 0

    while read -l line
        set -a lines "$line"
        # Strip ANSI SGR sequences before measuring terminal-cell width.
        set -l clean (string replace -ra '\e\[[0-9;]*m' '' -- "$line")
        set -l width (string length --visible -- "$clean")
        if test "$width" -gt "$max_width"
            set max_width "$width"
        end
    end

    set -l padding (math "max(0, floor(($columns - $max_width) / 2))")
    for line in $lines
        printf "%*s%s\n" "$padding" "" "$line"
    end
end

function horizontal_rule
    set -l columns 80
    if isatty stdout
        set -l detected (command tput cols 2>/dev/null)
        if string match -rq '^[0-9]+$' -- "$detected"; and test "$detected" -gt 0
            set columns "$detected"
        end
    end
    string repeat -n "$columns" "─"
    printf "\n"
end
