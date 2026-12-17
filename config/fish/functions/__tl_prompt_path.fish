# Where you are: the repository and the path inside it, or the shortened path from home.
function __tl_prompt_path -a top
    set -l icon $__tlp_i_dir
    set -l text
    # git names the top by its real path; $PWD may reach it through a link.
    set -l here (path resolve -- $PWD)
    if test -n "$top"; and string match -q -- "$top*" $here
        set icon $__tlp_i_repo
        set text (path basename -- $top)
        set -l inner (string sub -s (math (string length -- $top) + 1) -- $here)
        if test -n "$inner"
            set text $text(prompt_pwd --dir-length 1 --full-length-dirs 2 -- $inner)
        end
    else if test "$PWD" = "$HOME"
        set icon $__tlp_i_home
        set text '~'
    else
        set text (prompt_pwd --dir-length 1 --full-length-dirs 2)
    end
    set_color blue
    test -n "$icon"; and printf '%s%s' $icon $__tlp_gap
    set_color --bold blue
    printf '%s' $text
end
