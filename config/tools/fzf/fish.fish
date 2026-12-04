# FZF integration. Preserve user options and make this module safe to source repeatedly.
if command -q fzf; and not set -q __fish_fzf_initialized
    set -g __fish_fzf_initialized true
    set -l common_opts (string collect < "$XDG_CONFIG_HOME/dotfiles/tools/fzf/defaults")
    if set -q TERMUX_VERSION; or string match -q '*com.termux/files/usr' -- "$PREFIX"
        set common_opts "$common_opts --height=65%"
    else
        set common_opts "$common_opts --height=60%"
    end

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

    if command -q bat
        set -gx FZF_CTRL_T_OPTS "--preview 'bat --color=always --style=plain,numbers --line-range=:500 {}'"
    else if command -q batcat
        set -gx FZF_CTRL_T_OPTS "--preview 'batcat --color=always --style=plain,numbers --line-range=:500 {}'"
    end

    # Native Fish integration: Ctrl-R history, Ctrl-T files, and Alt-C dirs.
    fzf --fish | source

    abbr --add f fzf
    abbr --add fh 'fzf --hidden'
end
