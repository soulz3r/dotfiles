#!/usr/bin/env bash
_UI_APP_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$_UI_APP_ROOT/theme.sh"
source "$_UI_APP_ROOT/header.sh"
source "$_UI_APP_ROOT/terminal.sh"
source "$_UI_APP_ROOT/status.sh"
source "$_UI_APP_ROOT/progress.sh"
source "$_UI_APP_ROOT/prompt.sh"
source "$_UI_APP_ROOT/menu.sh"
source "$_UI_APP_ROOT/plan.sh"
source "$_UI_APP_ROOT/failure.sh"
source "$_UI_APP_ROOT/summary.sh"
unset _UI_APP_ROOT
