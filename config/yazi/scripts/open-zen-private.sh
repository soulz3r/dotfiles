#!/usr/bin/env bash
set -euo pipefail

if ! command -v zen-browser >/dev/null 2>&1; then
    printf 'Zen Browser executable not found: zen-browser\n' >&2
    exit 127
fi

if [[ $# -lt 1 ]]; then
    printf 'No file was passed to Zen Browser\n' >&2
    exit 2
fi

# Keep Yazi documents in their own persistent, private Zen profile.
# Later launches reuse this profile's running browser instance and tabs.
profile_dir="\${XDG_DATA_HOME:-$HOME/.local/share}/zen-yazi-private"
mkdir -p "$profile_dir"

cat > "$profile_dir/user.js" <<'PREFS'
user_pref("browser.privatebrowsing.autostart", true);
PREFS

# --new-tab reuses this profile's running instance instead of creating a
# separate private window for every file. The regular Zen profile is untouched.
exec zen-browser --profile "$profile_dir" --new-tab "$@"
