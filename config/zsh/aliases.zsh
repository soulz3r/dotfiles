# Keep the existing LSD aliases from the shared shell configuration.
alias tree='lsd --tree'

# Use bat when installed, without replacing the system cat otherwise.
if command -v bat >/dev/null 2>&1; then
    alias cat='bat'
elif command -v batcat >/dev/null 2>&1; then
    alias cat='batcat'
fi

alias grep='grep --color=auto'
alias diff='diff --color=auto'
alias df='df -h'
alias -- -='cd -'

# Git log views.
alias glog='PAGER="less -F -X" git log'
alias gadog='PAGER="less -F -X" git log --all --decorate --oneline --graph'
