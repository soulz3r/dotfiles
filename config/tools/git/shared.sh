# Git helpers

alias g='git'

# Add
alias gaa='git add --all'
alias gap='git add --patch'
alias gba='git branch --all'
ga() {
	git add "$@"
}

# Status
alias gss='git status'

# Commit
gcm() {
	git commit -m "$*"
}
alias gca='git commit --amend --no-edit'
gcam() {
	git commit --amend -m "$*"
}

# Rebase
gri() {
	git rebase -i "$@"
}
alias grc='git rebase --continue'

# Restore
alias gra='git restore .'

# Diff & Logs
alias gd='git diff'
gdf() {
	git diff "$@"
}
alias gds='git diff --staged'
alias gl='git log'
alias gll='git log --graph --decorate'

# Push & Pull
alias gp='git pull'
alias gps='git push'
alias gpl='git push --force-with-lease'

# Branch & Switch
gsw() {
	git switch "$@"
}
gbd() {
	git branch --delete "$@"
}
