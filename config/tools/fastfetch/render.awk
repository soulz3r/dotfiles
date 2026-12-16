# Fastfetch's pipe mode gives us plain module text without cursor controls.
# This renderer owns the final layout and applies the MinMax Phosphor colors.

function spaces(count) {
    return sprintf("%*s", count, "")
}

function paint(color, value) {
    return "\033[" color "m" value "\033[0m"
}

BEGIN {
    while ((getline line < logo_file) > 0) {
        sub(/\$[1-9]/, "", line)
        logo[++logo_count] = line
        if (length(line) > logo_width) {
            logo_width = length(line)
        }
    }
    close(logo_file)
}

{
    info[++info_count] = $0

    split_at = index($0, "  ")
    if (split_at > 0) {
        key = substr($0, 1, split_at - 1)
        value = substr($0, split_at + 2)

        if (length(key) > key_width) {
            key_width = length(key)
        }
        if (length(value) > value_width) {
            value_width = length(value)
        }
    } else if (length($0) > plain_width) {
        plain_width = length($0)
    }
}

END {
    info_width = key_width + 2 + value_width
    if (plain_width > info_width) {
        info_width = plain_width
    }

    block_width = logo_width > info_width ? logo_width : info_width
    outer_padding = int((columns - block_width) / 2)
    if (outer_padding < 0) {
        outer_padding = 0
    }

    logo_padding = outer_padding + int((block_width - logo_width) / 2)

    print ""
    for (i = 1; i <= logo_count; ++i) {
        printf "%s%s%s\n", spaces(logo_padding), paint("38;2;184;228;155", logo[i]), ""
    }

    if (logo_count > 0 && info_count > 0) {
        print ""
    }

    for (i = 1; i <= info_count; ++i) {
        line = info[i]
        printf "%s", spaces(outer_padding)

        if (line ~ /^[─]+$/) {
            print paint("38;2;83;107;91", line)
            continue
        }

        split_at = index(line, "  ")
        if (split_at > 0) {
            key = substr(line, 1, split_at - 1)
            value = substr(line, split_at + 2)
            printf "%s%s%s", paint("38;2;184;228;155", key), spaces(key_width - length(key) + 2), ""

            if (key == "Colors") {
                palette[1] = "38;2;184;228;155"
                palette[2] = "38;2;145;223;121"
                palette[3] = "38;2;131;217;208"
                palette[4] = "38;2;141;188;240"
                palette[5] = "38;2;189;167;242"
                palette[6] = "38;2;242;173;114"
                for (j = 1; j <= length(value); ++j) {
                    color = palette[((j - 1) % 6) + 1]
                    printf "\033[%sm%s", color, substr(value, j, 1)
                }
                print "\033[0m"
            } else {
                print paint("38;2;198;202;216", value)
            }
        } else if (i == 1) {
            print paint("38;2;215;233;195", line)
        } else {
            print paint("38;2;198;202;216", line)
        }
    }
}
