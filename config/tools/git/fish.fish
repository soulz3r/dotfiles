# Git abbreviations. These expand at the command line; no wrapper functions.

abbr --add g git

# Add
abbr --add ga 'git add'
abbr --add gaa 'git add --all'
abbr --add gap 'git add --patch'

# Branch and switch
abbr --add gb 'git branch'
abbr --add gba 'git branch --all'
abbr --add gbd 'git branch --delete'
abbr --add gsw 'git switch'
abbr --add gswc 'git switch --create'

# Commit
abbr --add gc 'git commit'
abbr --add gcm 'git commit --message'
abbr --add gca 'git commit --amend'
abbr --add gcan 'git commit --amend --no-edit'

# Inspect
abbr --add gs 'git status --short --branch'
abbr --add gss 'git status'
abbr --add gd 'git diff'
abbr --add gds 'git diff --staged'
abbr --add gl 'git log --oneline --graph --decorate'
abbr --add gll 'git log --graph --decorate'

# Remote
abbr --add gf 'git fetch'
abbr --add gp 'git pull'
abbr --add gps 'git push'
abbr --add gpsu 'git push --set-upstream origin HEAD'
abbr --add gcl 'git clone'

# Restore
abbr --add gr 'git restore'
abbr --add grs 'git restore --staged'

# Stash
abbr --add gst 'git stash push'
abbr --add gstl 'git stash list'
abbr --add gsta 'git stash apply'
abbr --add gstp 'git stash pop'
