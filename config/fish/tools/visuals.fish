# An on-demand C-themed color-cycle animation. No startup delay.

function fish_splash --description "Play the animated C color-cycle splash"
    if not isatty stdout
        printf "fish_splash: requires an interactive terminal\n" >&2
        return 1
    end

    set -l palette 108 109 150 223 214 167

    for frame in (seq 1 12)
        set -l offset (math "($frame - 1) % 6")

        set -l row 1
        for glyph in "    ███████" "  ██" " ██" " ██" "  ██" "    ███████"
            set -l color_index (math "(($row + $offset - 1) % 6) + 1")
            printf "\e[38;5;%sm%s\e[0m\n" "$palette[$color_index]" "$glyph"
            set row (math "$row + 1")
        end

        if test $frame -lt 12
            printf "\e[6A"
            sleep 0.07
        end
    end

    printf "\n  C, without the ceremony.\n"
end

abbr --add splash fish_splash
