#!/usr/bin/env sh

# Shared environment for Bash and Zsh.
if [ "$(uname -s)" = "FreeBSD" ] && [ -d /usr/local/llvm19/bin ]; then
    PATH="/usr/local/llvm19/bin:$PATH"
fi

PATH="$HOME/.local/bin:$PATH"
export PATH

: "${PROJECTS_DIR:=$HOME/projects}"
: "${EDITOR:=nvim --wait}"
: "${VISUAL:=$EDITOR}"
export PROJECTS_DIR EDITOR VISUAL
