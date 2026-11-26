#!/usr/bin/env bash
set -euo pipefail
LAUNCHER_HOME="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
[[ $# -le 1 && ( $# -eq 0 || "$1" == --gui ) ]] || exit 2
gui_only=0
[[ "${1:-}" != --gui ]] || gui_only=1
source "$LAUNCHER_HOME/lib/desktop-entry.sh"
application_directories=("${XDG_DATA_HOME:-$HOME/.local/share}/applications")
IFS=: read -r -a xdg_data_dirs <<< "${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
for data_dir in "${xdg_data_dirs[@]}"; do
    [[ -n "$data_dir" ]] && application_directories+=("$data_dir/applications")
done
declare -A seen_desktop_ids=()
for applications_dir in "${application_directories[@]}"; do
    [[ -d "$applications_dir" ]] || continue
    while IFS= read -r -d '' desktop_file; do
        relative_path="${desktop_file#"$applications_dir/"}"
        desktop_id="${relative_path//\//-}"
        desktop_id="${desktop_id%.desktop}"
        # User entries take precedence, including Hidden=true tombstones.
        [[ -n "${seen_desktop_ids[$desktop_id]+present}" ]] && continue
        seen_desktop_ids["$desktop_id"]=1
        metadata="$(desktop_entry_metadata "$desktop_file")" || continue
        IFS=
        printf '%s\t%s\n' "$name" "$desktop_id"
    done < <(find "$applications_dir" -type f -name '*.desktop' -print0 | LC_ALL=C sort -z)
done | LC_ALL=C sort -f -t $'\t' -k1,1 -k2,2
\034' read -r name hidden no_display type try_exec only_show_in not_show_in terminal <<< "$metadata"
        desktop_entry_is_visible "$hidden" "$no_display" "$try_exec" "$only_show_in" "$not_show_in" || continue
        if (( gui_only )) && [[ "$terminal" == true ]]; then
            continue
        fi
        printf '%s\t%s\n' "$name" "$desktop_id"
    done < <(find "$applications_dir" -type f -name '*.desktop' -print0 | LC_ALL=C sort -z)
done | LC_ALL=C sort -f -t $'\t' -k1,1 -k2,2
