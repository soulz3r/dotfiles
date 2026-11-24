#!/usr/bin/env bash
# ============================================================
# Interactive shell
# ============================================================

[[ $- == *i* ]] || return 0


# ============================================================
# TLStore programs
# ============================================================

export PATH="$HOME/.local/bin:$PATH"


# ============================================================
# Termux Launcher integration
# ============================================================

if [[ -f "$HOME/.termux/shell-integration/termux-launcher.bash" ]]; then
  source "$HOME/.termux/shell-integration/termux-launcher.bash"
fi


# ============================================================
# Oh My Posh
# ============================================================

if command -v oh-my-posh >/dev/null 2>&1; then
  eval "$(oh-my-posh init bash --config "$HOME/.config/fish/zen.toml")"
fi


# ============================================================
# Fastfetch
# ============================================================

if command -v fastfetch >/dev/null 2>&1; then
  fastfetch
fi


# ============================================================
# FZF
# ============================================================

if command -v fzf >/dev/null 2>&1; then
  eval "$(fzf --bash)"

  export FZF_DEFAULT_OPTS="
  --color=fg:#9acb78,bg:-1,fg+:#c4e6a0,bg+:#344b32
  --color=hl:#d6a45d,hl+:#efc477
  --color=info:#a7c080,prompt:#a7c080,pointer:#e67e80
  --color=marker:#a7c080,spinner:#a7c080,header:#a7c080
  --color=border:#58734a,label:#a7c080
  "

  if command -v fd >/dev/null 2>&1; then
    export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
  elif command -v rg >/dev/null 2>&1; then
    export FZF_DEFAULT_COMMAND='rg --files --hidden -g "!.git"'
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
  fi
fi


# ============================================================
# Zoxide
# ============================================================

if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init --cmd cd bash)"
fi


# ============================================================
# LSD
# ============================================================

if command -v lsd >/dev/null 2>&1; then
  alias ls='lsd'
  alias ll='lsd -l'
  alias la='lsd -a'
  alias lla='lsd -la'
  alias lt='lsd --tree'
fi


# ============================================================
# Preview settings
# ============================================================

export BAT_THEME="TwoDark"


# ============================================================
# Navigation helpers
# ============================================================

mkcd() {
  mkdir -p -- "$1" && cd -- "$1"
}

fcd() {
  local dir
  dir=$(find "${1:-.}" -type d 2>/dev/null | fzf) || return
  cd -- "$dir"
}

croot() {
  cd "$(git rev-parse --show-toplevel 2>/dev/null || printf '.')"
}


# ============================================================
# Project picker
# ============================================================

cproj() {
  local projects="${PROJECTS_DIR:-$HOME/projects}"
  local dir

  [[ -d "$projects" ]] || {
    printf 'Projects directory not found: %s\n' "$projects"
      return 1
  }

dir=$(find "$projects" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | fzf) || return
cd -- "$dir"
}


# ============================================================
# File picker
# ============================================================

fopen() {
  local file
  file=$(find "${1:-.}" -type f 2>/dev/null | fzf) || return
  "${EDITOR:-nvim}" "$file"
}

tfiles() {
  fopen "$@"
}


# ============================================================
# Git helpers
# ============================================================

gaa(){
  git add .
}

ga(){
  git add $@
}

gcm(){
  git commit -m "$1"
}

gca(){
  git commit --amend --no-edit
}

gcam(){
  git commit --amend "$1"
}

gri(){
  git rebase -i $1
}

grc(){
  git rebase --continue
}

gp(){
  git pull
}

gps(){
  git push
}

gpl(){
  git push --force-with-lease
}

gss(){
  git status
}

gsb(){
  git switch $1
}

gl(){
  git log
}

gd(){
  git diff
}

gdf(){
  git diff $1
}

fbr() {
  local branch

  branch=$(git branch --all --sort=-committerdate |
    sed 's/^[* ]*//' |
    fzf) || return

  branch="${branch#remotes/origin/}"
  git switch "$branch"
}

fbd() {
  local branch

  branch=$(git branch --format='%(refname:short)' | fzf) || return
  git branch -d "$branch"
}

fshow() {
  local commit

  commit=$(git log --oneline --decorate --all | fzf | awk '{print $1}') || return
  git show "$commit"
}


# ============================================================
# Ripgrep picker
# ============================================================

frg() {
  local selected file line

  selected=$(rg --line-number --no-heading --color=always "${1:-.}" |
    fzf --ansi --delimiter ':' \
    --preview 'bat --style=numbers --color=always --highlight-line {2} {1}' \
    --preview-window 'right,60%,border-left') || return

  file=$(printf '%s\n' "$selected" | cut -d: -f1)
  line=$(printf '%s\n' "$selected" | cut -d: -f2)

  "${EDITOR:-nvim}" "+$line" "$file"
}

# ============================================================
# pkg updater
# ============================================================

if [[ -n "${TERMUX_VERSION:-}" ]]; then

  pud(){
    pkg update
  }

  pul(){
    apt list --upgradable
  }

  pug(){
    pkg upgrade -y
  }

  pki(){
    pkg install $@
  }

  pks(){
    pkg search $@
  }

fi
