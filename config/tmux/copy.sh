#!/bin/sh

# Send tmux selections to the platform clipboard when a provider is available.
if command -v termux-clipboard-set >/dev/null 2>&1; then
	exec termux-clipboard-set
elif command -v wl-copy >/dev/null 2>&1; then
	exec wl-copy
elif command -v xclip >/dev/null 2>&1; then
	exec xclip -selection clipboard -in
elif command -v xsel >/dev/null 2>&1; then
	exec xsel --clipboard --input
fi

# No desktop clipboard provider: tmux still keeps the copied buffer.
cat >/dev/null
