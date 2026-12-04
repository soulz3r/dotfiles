#!/usr/bin/env sh

# Shared XDG environment for Bash and Zsh.
: "${XDG_CONFIG_HOME:=$HOME/.config}"
: "${XDG_CACHE_HOME:=$HOME/.cache}"
: "${XDG_DATA_HOME:=$HOME/.local/share}"
: "${XDG_STATE_HOME:=$HOME/.local/state}"
export XDG_CONFIG_HOME XDG_CACHE_HOME XDG_DATA_HOME XDG_STATE_HOME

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

if [ -z "${PROJECTS_DIR:-}" ]; then
    if [ -d "$HOME/Projects" ]; then
        PROJECTS_DIR="$HOME/Projects"
    elif [ -d "$HOME/projects" ]; then
        PROJECTS_DIR="$HOME/projects"
    else
        PROJECTS_DIR="$HOME/Projects"
    fi
fi
: "${EDITOR:=nvim --wait}"
: "${VISUAL:=$EDITOR}"
export PROJECTS_DIR EDITOR VISUAL
