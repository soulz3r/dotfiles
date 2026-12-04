#!/usr/bin/env sh

# Shared environment for Bash and Zsh.
if [ "$(uname -s)" = "FreeBSD" ] && [ -d /usr/local/llvm19/bin ]; then
    case ":$PATH:" in
        *:/usr/local/llvm19/bin:*) ;;
        *) PATH="/usr/local/llvm19/bin:$PATH" ;;
    esac
fi

case ":$PATH:" in
    *:"$HOME/.local/bin":*) ;;
    *) PATH="$HOME/.local/bin:$PATH" ;;
esac
export PATH

: "${PROJECTS_DIR:=$HOME/projects}"
: "${EDITOR:=nvim --wait}"
: "${VISUAL:=$EDITOR}"
export PROJECTS_DIR EDITOR VISUAL
