# Interactive Git workflows. Commands remain defined if dependencies appear later.
function __fish_git_ui_require --argument-names caller
    if not command -q fzf
        printf "%s: fzf is not installed\n" "$caller" >&2
        return 127
    end
    if not command -q git
        printf "%s: git is not installed\n" "$caller" >&2
        return 127
    end
    if not command git rev-parse --is-inside-work-tree >/dev/null 2>&1
        printf "%s: not inside a Git repository\n" "$caller" >&2
        return 1
    end
end

function fbr --description "Fuzzy-switch to a local Git branch"
    __fish_git_ui_require fbr; or return $status
    set -l preview_window right,50%,border-left
    if set -q TERMUX_VERSION; or string match -q '*com.termux/files/usr' -- "$PREFIX"
        set preview_window down,45%,border-top
    end

    set -l branch (command git branch --format="%(refname:short)" | command fzf \
        --prompt="branch > " \
        --height=75% \
        --preview-window="$preview_window" \
        --preview="git log --oneline --decorate --color=always -12 {}")
    or return
    command git switch -- "$branch"
end

function fbd --description "Interactively delete a local Git branch"
    __fish_git_ui_require fbd; or return $status
    set -l current (command git branch --show-current)
    set -l choices
    for name in (command git branch --format="%(refname:short)")
        if test "$name" != "$current"
            set -a choices "$name"
        end
    end
    if test (count $choices) -eq 0
        printf "fbd: no other local branches to delete\n"
        return 0
    end

    set -l preview_window right,50%,border-left
    if set -q TERMUX_VERSION; or string match -q '*com.termux/files/usr' -- "$PREFIX"
        set preview_window down,45%,border-top
    end
    set -l branch (printf "%s\n" $choices | command fzf \
        --prompt="delete branch > " \
        --height=75% \
        --preview-window="$preview_window" \
        --preview="git log --oneline --decorate --color=always -12 {}")
    or return

    read -l -P "Delete branch '$branch' with git branch -d? [y/N] " answer
    if test "$answer" = y; or test "$answer" = Y
        command git branch --delete -- "$branch"
    else
        printf "Cancelled. Branch left untouched.\n"
    end
end

function fshow --description "Browse recent commits and inspect one"
    __fish_git_ui_require fshow; or return $status
    set -l preview_window right,55%,border-left
    if set -q TERMUX_VERSION; or string match -q '*com.termux/files/usr' -- "$PREFIX"
        set preview_window down,50%,border-top
    end
    set -l entry (command git log -80 --format="%h %s" | command fzf \
        --prompt="commit > " \
        --height=85% \
        --preview-window="$preview_window" \
        --preview="git show --color=always --stat --patch {1}")
    or return

    set -l hash (string split -m 1 " " -- "$entry")
    if test -n "$hash[1]"
        command git show "$hash[1]"
    end
end
