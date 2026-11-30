# Runtime smoke test for the actual config modules and the FZF preview pipeline.
set -l root (path dirname (path dirname (status filename)))
set -g __fish_config_dir "$root"

source "$root/tools/cheatsheet.fish"
source "$root/tools/navigation.fish"
source "$root/tools/menu.fish"
source "$root/tools/search.fish"
source "$root/tools/process.fish"
source "$root/tools/git-ui.fish"
source "$root/conf.d/dispatch.fish"

abbr --add --global cheatsheet_smoke_abbr 'printf smoke'
source "$root/tests/cheatsheet-fixtures.fish"
set -gx EDITOR nvim

set -l entries (__fish_cheatsheet_entries)
if test (count $entries) -eq 0
    printf "FAIL: cheatsheet generated no entries\n" >&2
    exit 1
end
if string match -q -- '*fzf-history-widget*' $entries
    printf "FAIL: unrelated FZF internals leaked into the cheatsheet\n" >&2
    exit 1
end
if string match -q -- '*__fish_cheatsheet_clean*' $entries
    printf "FAIL: private cheatsheet helpers leaked into the list\n" >&2
    exit 1
end
if not string match -q -- '*cheatsheet_smoke_abbr*' $entries
    printf "FAIL: abbreviation missing from cheatsheet\n" >&2
    exit 1
end
if not string match -q -- '*mkcd*Create a directory and enter it*' $entries
    printf "FAIL: public function or its description missing\n" >&2
    exit 1
end

# The real public-function path must preserve croot's source formatting.
set -l function_entry
for entry in $entries
    if string match -q -- '*croot*Jump to the current Git repository root*' "$entry"
        set function_entry "$entry"
        break
    end
end
if test -z "$function_entry"
    printf "FAIL: croot function entry missing\n" >&2
    exit 1
end

if not string match -q -- '*rev-parse*' "$function_entry"
    printf "FAIL: function source is not searchable in FZF entries\n" >&2
    exit 1
end
set -l rendered_header (printf '%s\n' "$function_entry" | command awk -F '\t' -f "$root/tools/cheatsheet-preview.awk" | string collect)
set -l rendered_body (printf '%s\n' "$function_entry" | command cut -f4 | command base64 -d | string collect)
if not string match -q -- '*croot*' "$rendered_header"
    printf "FAIL: croot declaration missing from preview header\n" >&2
    exit 1
end
if not printf '%s\n' "$rendered_body" | grep -Fq '    set -l root (command git rev-parse --show-toplevel 2>/dev/null)'
    printf "FAIL: croot body was flattened or truncated\n" >&2
    exit 1
end

# Also verify that literal backslash sequences survive the TSV encoding.
set -l fixture_source (functions --no-details cheatsheet_smoke_function | string collect)
set -l fixture_entry (__fish_cheatsheet_add FUNCTION cheatsheet_smoke_function "Smoke test function description" "$fixture_source")
set -l fixture_preview (printf '%s\n' "$fixture_entry" | command cut -f4 | command base64 -d)
if not printf '%s\n' "$fixture_preview" | grep -Fq '    printf "smoke\\n"'
    printf "FAIL: escaped backslash in the cheatsheet preview was corrupted\n" >&2
    exit 1
end
if not string match -q -- '*ALIAS*cheatsheet_smoke_alias*' $entries
    printf "FAIL: alias missing from cheatsheet\n" >&2
    exit 1
end
if not functions -q fopen; or not functions -q tfiles
    printf "FAIL: file picker functions should exist without FZF at startup\n" >&2
    exit 1
end
if not functions -q fmenu; or not functions -q fkill; or not functions -q frg
    printf "FAIL: interactive commands should be defined without optional tools\n" >&2
    exit 1
end
if not string match -q -- '*EDITOR*' $entries
    printf "FAIL: editor setting missing from cheatsheet\n" >&2
    exit 1
end
if not string match -q -- '*fish_key_bindings*' $entries
    printf "FAIL: Fish key-binding setting missing from cheatsheet\n" >&2
    exit 1
end
if not string match -q -- '*DEPENDENCY*' $entries
    printf "FAIL: dependency status missing from cheatsheet\n" >&2
    exit 1
end
set -gx COLUMNS 20
set -l centered (printf "\e[31mX\e[0m\n" | center)
set -l center_prefix (string sub -l 9 -- "$centered")
if test "$center_prefix" != "         "
    printf "FAIL: center did not account for ANSI control sequences\n" >&2
    exit 1
end

set -l project_root (command mktemp -d)
command mkdir -p "$project_root/nested/rust-app"
command touch "$project_root/nested/rust-app/Cargo.toml"
set -l projects (__fish_project_directories "$project_root")
if not string match -q -- '*rust-app*' $projects
    printf "FAIL: project discovery missed a nested Cargo project\n" >&2
    command rm -rf -- "$project_root"
    exit 1
end
command rm -rf -- "$project_root"


if set -q FISH_CHEATSHEET_RUN_FZF
    # The fake FZF selects the first menu entry, which dispatches to the cheatsheet.
    fmenu >/dev/null
    or exit 1

    # Run the cheatsheet directly afterwards so captured data belongs to it.
    fish_cheatsheet >/dev/null
    or exit 1
    if not grep -q 'WHAT IT DOES' "$FZF_TEST_PREVIEW"
        printf "FAIL: generated FZF preview did not execute\n" >&2
        exit 1
    end
    if not grep -q 'function fbr' "$FZF_TEST_PREVIEW"; or not grep -q '    set -l preview_window' "$FZF_TEST_PREVIEW"
        printf "FAIL: preview did not render the multiline fbr definition\n" >&2
        exit 1
    end
end

abbr --erase cheatsheet_smoke_abbr
functions --erase cheatsheet_smoke_function
functions --erase cheatsheet_smoke_alias
printf "PASS: Fish config runtime and cheatsheet preview\n"
