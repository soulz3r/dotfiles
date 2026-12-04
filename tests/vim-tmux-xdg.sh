#!/usr/bin/env bash
set -euo pipefail

fail() { printf 'FAIL %s\n' "$*" >&2; exit 1; }
pass() { printf 'PASS %s\n' "$*"; }

vimrc="config/vim/vimrc"
symlinks="utils/symlinks"
tmux="config/tmux/tmux.conf"

grep -Fq "let &viminfofile = s:vim_state_dir . '/viminfo'" "$vimrc" || fail "Vim info file must live under XDG state"
grep -Fq "let &undodir = s:vim_state_dir . '/undo'" "$vimrc" || fail "Vim undo files must live under XDG state"
grep -Fq "let &runtimepath = s:vim_config_dir . ',' . &runtimepath" "$vimrc" || fail "Vim XDG config directory must be in runtimepath"
[[ -f config/vim/colors/minmax-phosphor.vim ]] || fail "Native Minmax Phosphor colorscheme must exist"
! grep -Fq 'HOME/.vim/' "$vimrc" || fail "Vim config must not create state under ~/.vim"

grep -Fq 'managed by dotfiles: Vim XDG launcher' "$symlinks" || fail "Vim must install an XDG startup launcher"
grep -Fq "fnameescape(s:vim_config_home . '/vim/vimrc')" "$symlinks" || fail "Vim launcher must source the XDG vimrc"
grep -Fq 'managed by dotfiles: tmux XDG launcher' "$symlinks" || fail "tmux must install an XDG startup launcher"
grep -Fq 'source-file "$dest_dir/tmux.conf"' "$symlinks" || fail "tmux launcher must source the XDG config"
! grep -Fq 'check_existing "$source_file" "$HOME/.tmux.conf"' "$symlinks" || fail "tmux must not symlink its full config into HOME"

grep -Fq 'set-option -g status on' "$tmux" || fail "tmux status bar must remain enabled"
grep -Fq 'copy-pipe-and-cancel' "$tmux" || fail "tmux clipboard binding must remain enabled"

pass "Vim and tmux XDG startup/state"
