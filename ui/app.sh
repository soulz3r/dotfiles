#!/usr/bin/env bash
_UI_APP_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$_UI_APP_ROOT/theme.sh"
source "$_UI_APP_ROOT/terminal.sh"
source "$_UI_APP_ROOT/status.sh"
source "$_UI_APP_ROOT/progress.sh"
source "$_UI_APP_ROOT/prompt.sh"
source "$_UI_APP_ROOT/menu.sh"
unset _UI_APP_ROOT
