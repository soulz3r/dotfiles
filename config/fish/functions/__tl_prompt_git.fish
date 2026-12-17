# The git segment, or nothing outside a repository. Where the repository is only changes with the
# folder (or a git command), so that is asked once per folder; each prompt then costs one porcelain
# v2 status, which carries the branch, its distance from upstream and the stash.
function __tl_prompt_git
    if test "$__tlp_where_pwd" != "$PWD"
        set -g __tlp_where_pwd $PWD
        set -g __tlp_where (command git rev-parse --show-toplevel --absolute-git-dir 2>/dev/null)
        set -e __tlp_no_refresh
    end
    set -q __tlp_where[2]; or return 1
    set -l top $__tlp_where[1]
    set -l gitdir $__tlp_where[2]

    # The status never takes the index lock, so another git command is never refused it; git's
    # trace, on descriptor 3, says how many files it had to read and how many had changed.
    set -l args --no-optional-locks status --porcelain=v2 --branch --show-stash --ignore-submodules=dirty
    test "$tl_prompt_git_untracked" = 0; and set -a args --untracked-files=no
    set -l st (GIT_TRACE2_EVENT=3 GIT_TRACE2_EVENT_NESTING=2 command git $args 3>&1 2>/dev/null)
    or return 1
    # Files read, then files changed: git refreshes the index before it counts.
    set -l counts (string replace -rf '.*"key":"(?:refresh/sum_scan|count/changed)","value":"(\d+)".*' '$1' -- $st)
    set st (string match -v -- '{*' $st)

    # A file touched but not changed (a build, a formatter, an agent) is read again on every
    # prompt until the index is refreshed, which a lock-free status cannot do: 66 ms a prompt
    # instead of 12 in a 700-file repository. More files read than changed means that, so refresh
    # the index once. Where it cannot be written, stop trying until the folder or a git command.
    if set -q counts[2]; and test $counts[1] -gt $counts[2]; and not set -q __tlp_no_refresh
        command git update-index -q --refresh >/dev/null 2>&1
        test $status -le 1; or set -g __tlp_no_refresh
    end

    set -l head (string replace -rf '^# branch\.head ' '' -- $st)
    set -l oid (string replace -rf '^# branch\.oid ' '' -- $st)
    set -l upstream (string replace -rf '^# branch\.upstream ' '' -- $st)
    set -l ab (string match -rg '^# branch\.ab \+(\d+) -(\d+)$' -- $st)
    set -l stash (string replace -rf '^# stash ' '' -- $st)

    # The branch links to its page on the remote (OSC 8): a tap offers to open it.
    set -l remote origin
    test -n "$upstream"; and set remote (string split -m1 / -- $upstream)[1]
    if test "$__tlp_web_key" != "$top:$remote"
        set -g __tlp_web_key "$top:$remote"
        set -g __tlp_web (__tl_prompt_web (command git config --get remote.$remote.url 2>/dev/null))
    end

    set -l label
    set -l link
    if test "$head" = '(detached)'
        set label (__tl_prompt_pair $__tlp_i_commit (string sub -l 7 -- $oid))
        test -n "$__tlp_web"; and set link $__tlp_web/commit/$oid
    else
        set label (__tl_prompt_pair $__tlp_i_branch (string shorten -m 24 -- $head))
        if test -n "$__tlp_web"
            set -l b (string escape --style=url -- $head)
            switch $__tlp_web
                case 'https://github.com/*'
                    set link $__tlp_web/tree/$b
                case 'https://gitlab.*'
                    set link $__tlp_web/-/tree/$b
                case 'https://codeberg.org/*'
                    set link $__tlp_web/src/branch/$b
                case '*'
                    set link $__tlp_web
            end
        end
    end

    set -l out
    # A conflict underlines the branch with a red squiggle, the way an editor marks an error.
    if string match -rq '^u ' -- $st
        set label (set_color --underline=curly --underline-color red)$label(set_color normal)
    end
    if test -n "$link"
        set label (printf '\e]8;;%s\e\\\\%s\e]8;;\e\\\\' $link $label)
    end
    set -a out (set_color brblack)$label

    # One dot per kind of change: staged green, changed yellow, untracked grey, conflict red.
    set -l dots
    string match -rq '^[12] [^.]' -- $st; and set -a dots (set_color green)$__tlp_i_staged
    string match -rq '^[12] .[^.]' -- $st; and set -a dots (set_color yellow)$__tlp_i_dirty
    string match -rq '^\? ' -- $st; and set -a dots (set_color brblack)$__tlp_i_untracked
    string match -rq '^u ' -- $st; and set -a dots (set_color red)$__tlp_i_conflict
    test -n "$dots"; and set -a out (string join '' $dots)

    if test -n "$ab[1]"; and test "$ab[1]" -gt 0
        set -a out (set_color cyan)$__tlp_i_ahead$ab[1]
    end
    if test -n "$ab[2]"; and test "$ab[2]" -gt 0
        set -a out (set_color cyan)$__tlp_i_behind$ab[2]
    end
    test -n "$stash"; and set -a out (set_color cyan)(__tl_prompt_pair $__tlp_i_stash $stash)

    # A rebase, merge, cherry-pick, revert or bisect in progress, with its step where git keeps one.
    set -l action
    set -l step
    set -l total
    if test -d $gitdir/rebase-merge
        set action rebase
        read step <$gitdir/rebase-merge/msgnum 2>/dev/null
        read total <$gitdir/rebase-merge/end 2>/dev/null
    else if test -d $gitdir/rebase-apply
        set action am
        test -f $gitdir/rebase-apply/rebasing; and set action rebase
        read step <$gitdir/rebase-apply/next 2>/dev/null
        read total <$gitdir/rebase-apply/last 2>/dev/null
    else if test -f $gitdir/MERGE_HEAD
        set action merge
    else if test -f $gitdir/CHERRY_PICK_HEAD
        set action cherry-pick
    else if test -f $gitdir/REVERT_HEAD
        set action revert
    else if test -f $gitdir/BISECT_LOG
        set action bisect
    end
    if test -n "$action"
        test -n "$step"; and test -n "$total"; and set action "$action $step/$total"
        set -a out (set_color yellow)(__tl_prompt_pair $__tlp_i_action $action)
    end

    printf '%s\n' $top
    string join ' ' -- $out
end
