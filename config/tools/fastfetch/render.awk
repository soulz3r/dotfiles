# Fastfetch's pipe mode gives us plain module text without cursor controls.
# This renderer owns the final layout and applies the MinMax Phosphor colors.

function spaces(count) {
    return sprintf("%*s", count, "")
}

function paint(color, value) {
    return "\033[" color "m" value "\033[0m"
}

# In the C locale, AWK counts UTF-8 bytes. Remove continuation bytes to count
# code points; hexadecimal escapes avoid octal-range parsing issues in Termux AWK.
# The logo and Fastfetch fields used here are single-cell glyphs.
function char_width(value, copy, continuation_bytes) {
    copy = value
    continuation_bytes = gsub(/[\x80-\xBF]/, "", copy)
    return length(value) - continuation_bytes
}

BEGIN {
    while ((getline line < logo_file) > 0) {
        sub(/\$[1-9]/, "", line)
        logo[++logo_count] = line
        if (char_width(line) > logo_width) {
            logo_width = char_width(line)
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

        if (char_width(key) > key_width) {
            key_width = char_width(key)
        }
        if (char_width(value) > value_width) {
            value_width = char_width(value)
        }
    } else if (char_width($0) > plain_width) {
        plain_width = char_width($0)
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
        printf "%s%s\n", spaces(logo_padding), paint("38;2;184;228;155", logo[i])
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
            printf "%s%s", paint("38;2;184;228;155", key), spaces(key_width - char_width(key) + 2)

            if (key == "Colors") {
                print paint("38;2;131;217;208", value)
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
