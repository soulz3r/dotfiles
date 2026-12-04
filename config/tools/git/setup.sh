#!/usr/bin/env bash

git config --global color.status always
git config --global color.status.header "bold 244"
git config --global color.status.branch "bold green"
git config --global color.status.added "bold blue"
git config --global color.status.changed "bold yellow"
git config --global color.status.untracked "bold magenta"
git config --global color.status.unmerged "bold red"

git config --global status.showUntrackedFiles all
git config --global status.submoduleSummary true
