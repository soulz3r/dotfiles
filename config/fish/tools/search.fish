# Search file contents interactively and jump to the selected match in Neovim.
function frg --description "Search project contents and open the selected match in Neovim"
    if not command -q rg
        printf "frg: ripgrep (rg) is not installed\n" >&2
        return 127
    end
    if not command -q fzf
        printf "frg: fzf is not installed\n" >&2
        return 127
    end
    if not command -q nvim
        printf "frg: nvim is not installed\n" >&2
        return 127
    end

    set -l query (string join " " -- $argv)
    if test -z "$query"
        read -l -P "search > " query
    end
    if test -z "$query"
        return 0
    end

    set -l matches (command rg \
        --line-number \
        --column \
        --no-heading \
        --color=never \
        --smart-case \
        --hidden \
        -g '!.git' \
        -g '!node_modules' \
        -- "$query" . 2>/dev/null)
    if test (count $matches) -eq 0
        printf "frg: no matches for %s\n" "$query"
        return 1
    end

    set -l match (printf "%s\n" $matches | command fzf \
        --delimiter ':' \
        --with-nth '1,2,4..' \
        --layout=reverse \
        --height=85% \
        --border=rounded \
        --prompt="search > " \
        --preview 'bat --style=numbers --color=always --highlight-line {2} {1} 2>/dev/null || sed -n "1,160p" {1}' \
        --preview-window=down,55%,border-top)
    or return

    # Split the rg file:line:column format. Spaces are preserved; colons in file names are ambiguous.
    set -l fields (string split -m 3 ':' -- "$match")
    if test (count $fields) -lt 3
        printf "frg: could not parse the selected search result\n" >&2
        return 1
    end
    set -l file "$fields[1]"
    set -l line "$fields[2]"
    if test -n "$file"; and string match -rq '^[0-9]+$' -- "$line"
        command nvim "+$line" -- "$file"
    else
        printf "frg: invalid file or line in selected result\n" >&2
        return 1
    end
end
