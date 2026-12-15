#!/usr/bin/env bash
ui_show_plan() { ui_transition PLAN || return 1; ((UI_QUIET)) && return 0; print_install_plan; }
