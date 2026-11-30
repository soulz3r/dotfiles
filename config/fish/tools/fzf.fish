# FZF integration. Preserve user options and make this module safe to source repeatedly.
if command -q fzf; and not set -q __fish_fzf_initialized
    set -g __fish_fzf_initialized true
    set -l common_opts "--style=minimal --height=60% --layout=reverse --border=rounded --info=inline-right"
    if set -q TERMUX_VERSION; or string match -q '*com.termux/files/usr' -- "$PREFIX"
        set common_opts "--style=minimal --height=65% --layout=reverse --border=rounded --info=inline-right"
    end

    # Minmax-inspired phosphor palette: bold green hierarchy, amber emphasis,
    # and no blue, cyan, or magenta. Keep the terminal background transparent.
    set -l colors "--color=fg:#9acb78,bg:-1,fg+:#c4e6a0,bg+:#344b32,hl:bold:#d6a45d,hl+:bold:#efc477,info:#c4e6a0,prompt:bold:#c4e6a0,pointer:bold:#c4e6a0,marker:bold:#c4e6a0,spinner:#9acb78,header:#9acb78,border:#58734a,label:#9acb78,query:#c4e6a0,gutter:-1"
    set common_opts "$common_opts $colors"

    # FZF reads this variable before explicit command-line options. Put the
    # defaults first so values supplied by the user later take precedence.
    set -gx FZF_DEFAULT_OPTS "$common_opts $FZF_DEFAULT_OPTS"

    if command -q fd
        set -q FZF_DEFAULT_COMMAND; or set -gx FZF_DEFAULT_COMMAND "fd --type f --hidden --exclude .git"
        set -q FZF_CTRL_T_COMMAND; or set -gx FZF_CTRL_T_COMMAND "$FZF_DEFAULT_COMMAND"
        set -q FZF_ALT_C_COMMAND; or set -gx FZF_ALT_C_COMMAND "fd --type d --hidden --exclude .git"
    else if command -q rg
        set -q FZF_DEFAULT_COMMAND; or set -gx FZF_DEFAULT_COMMAND "rg --files --hidden -g '!.git'"
        set -q FZF_CTRL_T_COMMAND; or set -gx FZF_CTRL_T_COMMAND "$FZF_DEFAULT_COMMAND"
    end

    # Native Fish integration: Ctrl-R history, Ctrl-T files, and Alt-C dirs.
    fzf --fish | source

    abbr --add f fzf
    abbr --add fh 'fzf --hidden'
end
