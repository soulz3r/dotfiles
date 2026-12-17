# tlstore's fish prompt: Pure's two-line layout, drawn with Nerd Font icons.
#
# The fish-shell bundle installs this as ~/.config/fish/conf.d/launcher-prompt.fish and replaces
# it on update (a copy you edited is kept, as for every file item). conf.d loads in name order,
# so personal.fish runs after this file: set any tl_prompt_* variable there, or define your own
# fish_prompt there and yours wins.
#
# Colours are ANSI names only, never hex. The launcher builds the terminal's sixteen colours from
# the wallpaper and keeps each one legible against what the text stands on, so this prompt follows
# the wallpaper, Terminal contrast and a light ground without reading a file, earlier prompts in
# the scrollback recolour with it, and over ssh or under a Termux:Styling scheme it takes that
# scheme's colours instead.
#
# Settings, all optional:
#   tl_prompt_icons          nerd or plain (default: nerd in the launcher's terminal, else plain)
#   tl_prompt_symbol         the prompt character (default ❯)
#   tl_prompt_duration       seconds a command must run before its time shows (default 5)
#   tl_prompt_git_untracked  0 skips untracked files, for very large repositories (default 1)
#   tl_prompt_transient      0 keeps earlier prompts whole instead of folding them (default 1)

status is-interactive; or return

# Git, path, and duration helpers are autoloaded from functions/ to keep this
# prompt entry point focused on setup and rendering.


# The icon set. Nerd glyphs need the launcher's bundled Symbols Nerd Font (3.5); elsewhere the
# plain set keeps Pure's own characters and leaves the pictures out.
function __tl_prompt_icons --on-variable tl_prompt_icons
    set -l mode $tl_prompt_icons
    if test -z "$mode"
        set mode plain
        if not set -q SSH_CONNECTION
            and begin
                test "$TERM_PROGRAM" = termux-launcher; or command -q launcherctl
            end
            set mode nerd
        end
    end
    if test "$mode" = nerd
        # Written as \U escapes: fish_indent turns the four-digit form into the glyph itself,
        # which most editors show as nothing at all.
        set -g __tlp_i_home \U0000f015 # fa-home
        set -g __tlp_i_dir \U0000f07b # fa-folder
        set -g __tlp_i_repo \U0000f401 # oct-repo
        set -g __tlp_i_branch \U0000e725 # dev-git_branch
        set -g __tlp_i_commit \U0000f417 # oct-git_commit
        # The change dots come from the text font: a symbol packed against another symbol is
        # squeezed into one cell while one before a space spreads over two, so icon dots in a
        # row would come out in two sizes.
        set -g __tlp_i_dirty ●
        set -g __tlp_i_staged ●
        set -g __tlp_i_untracked ●
        set -g __tlp_i_conflict ●
        set -g __tlp_i_ahead \U0000f431 # oct-arrow_up
        set -g __tlp_i_behind \U0000f433 # oct-arrow_down
        set -g __tlp_i_stash \U000f003c # md-archive
        set -g __tlp_i_action \U000f062d # md-source_merge
        set -g __tlp_i_venv \U000f0320 # md-language_python
        set -g __tlp_i_nix \U0000f313 # linux-nixos
        set -g __tlp_i_jobs \U0000f013 # fa-gear
        set -g __tlp_i_time \U000f051f # md-timer_sand
        set -g __tlp_i_fail \U000f0159 # md-close_circle
        set -g __tlp_i_ssh \U000f08c0 # md-ssh
        set -g __tlp_i_root \U000f140b # md-lightning_bolt
        # The launcher draws an icon two cells wide over the space after it, so one space would
        # leave the text touching the picture.
        set -g __tlp_gap '  '
    else
        set -g __tlp_i_home ''
        set -g __tlp_i_dir ''
        set -g __tlp_i_repo ''
        set -g __tlp_i_branch ''
        set -g __tlp_i_commit '@'
        set -g __tlp_i_dirty '*'
        set -g __tlp_i_staged '+'
        set -g __tlp_i_untracked '?'
        set -g __tlp_i_conflict '!'
        set -g __tlp_i_ahead '⇡'
        set -g __tlp_i_behind '⇣'
        set -g __tlp_i_stash '≡'
        set -g __tlp_i_action ''
        set -g __tlp_i_venv ''
        set -g __tlp_i_nix nix
        set -g __tlp_i_jobs '✦'
        set -g __tlp_i_time ''
        set -g __tlp_i_fail '✘'
        set -g __tlp_i_ssh ''
        set -g __tlp_i_root '#'
        set -g __tlp_gap ' '
    end
end
__tl_prompt_icons

# An icon and its text, with no gap when the plain set has no icon.
function __tl_prompt_pair -a icon text
    if test -n "$icon"
        printf '%s%s%s' $icon $__tlp_gap $text
    else
        printf '%s' $text
    end
end

# Who you are, shown only where it is news: over ssh, or as root. A phone calls itself
# "localhost", so the device name stands in for it.
set -g __tlp_host $hostname
if test "$__tlp_host" = localhost; and command -q getprop
    set -l device (getprop ro.product.device 2>/dev/null)
    test -n "$device"; and set __tlp_host $device
end
set -g __tlp_user $USER
test -n "$__tlp_user"; or set __tlp_user (id -un 2>/dev/null)

# OSC 7: tell the terminal where the shell is, so a new session or split opens here.
function __tl_prompt_cwd --on-variable PWD
    isatty stdout; or return
    printf '\e]7;file://%s%s\e\\\\' $hostname (string escape --style=url -- $PWD)
end
__tl_prompt_cwd

# A command's time and outcome show once, under the prompt that follows it; an empty Enter or a
# cancelled line draws a fresh prompt without them. Repaints (a vi mode change, a resize) keep
# whatever the prompt already showed.
function __tl_prompt_ran --on-event fish_postexec
    set -g __tlp_ran 1
    # git init, clone or a removed .git can move the repository under the same folder.
    string match -qr '^\s*git\b' -- $argv[1]; and set -e __tlp_where_pwd
end
function __tl_prompt_new --on-event fish_prompt
    if set -q __tlp_ran
        set -g __tlp_fresh 1
        set -e __tlp_ran
    else
        set -e __tlp_fresh
    end
end





function fish_mode_prompt
    # The prompt character shows the vi mode itself.
end

function fish_prompt
    set -l last $status
    set -l duration $CMD_DURATION
    set -l normal (set_color normal)

    set -l symbol ❯
    set -q tl_prompt_symbol; and set symbol $tl_prompt_symbol
    set -l symbol_color magenta
    test $last -ne 0; and set -q __tlp_fresh; and set symbol_color red
    # In vi mode the character turns round outside insert mode. Emacs bindings also call their
    # mode "default", so the bindings decide whether this applies at all.
    if contains -- "$fish_key_bindings" fish_vi_key_bindings fish_hybrid_key_bindings
        switch $fish_bind_mode
            case default replace_one visual
                set symbol ❮
        end
    end

    # An earlier prompt folds to its last directory and the character, so the scrollback reads as
    # the commands you ran.
    if contains -- --final-rendering $argv
        set -l here (path basename -- $PWD)
        test "$PWD" = "$HOME"; and set here '~'
        printf '%s%s%s %s%s%s ' (set_color brblack) $here $normal (set_color $symbol_color) $symbol $normal
        return
    end

    # Pure's blank line between one command's output and the next prompt, except at the top.
    set -q __tlp_drawn; and echo
    set -g __tlp_drawn 1

    set -l line
    if fish_is_root_user
        set -a line (set_color --bold red)(__tl_prompt_pair $__tlp_i_root $__tlp_user)$normal
    else if set -q SSH_CONNECTION
        set -a line (set_color brblack)(__tl_prompt_pair $__tlp_i_ssh "$__tlp_user@$__tlp_host")$normal
    end

    set -l git (__tl_prompt_git)
    set -a line (__tl_prompt_path $git[1])$normal
    test -n "$git[2]"; and set -a line $git[2]$normal

    set -l jobs (count (jobs -p 2>/dev/null))
    test $jobs -gt 0; and set -a line (set_color brblack)(__tl_prompt_pair $__tlp_i_jobs $jobs)$normal

    if set -q __tlp_fresh
        set -l threshold 5
        set -q tl_prompt_duration; and set threshold $tl_prompt_duration
        if test -n "$duration"; and test $duration -ge (math "$threshold * 1000")
            set -a line (set_color yellow)(__tl_prompt_pair $__tlp_i_time (__tl_prompt_duration $duration))$normal
        end
        if test $last -ne 0
            set -l what $last
            test $last -gt 128; and set what (fish_status_to_signal $last)
            set -a line (set_color red)(__tl_prompt_pair $__tlp_i_fail $what)$normal
        end
    end

    string join ' ' -- $line

    # The second line: what the next command runs inside, then the character.
    if set -q VIRTUAL_ENV
        printf '%s%s%s ' (set_color --italics brblack) (__tl_prompt_pair $__tlp_i_venv (path basename -- $VIRTUAL_ENV)) $normal
    end
    if set -q IN_NIX_SHELL
        printf '%s%s%s ' (set_color --italics brblack) $__tlp_i_nix $normal
    end
    printf '%s%s%s ' (set_color $symbol_color) $symbol $normal
end

# Earlier prompts fold (fish's transient prompt) unless tl_prompt_transient is 0. Read whenever it
# changes, since personal.fish sets it after this file has run.
function __tl_prompt_transient --on-variable tl_prompt_transient
    if test "$tl_prompt_transient" = 0
        set -g fish_transient_prompt 0
    else
        set -g fish_transient_prompt 1
    end
end
__tl_prompt_transient
