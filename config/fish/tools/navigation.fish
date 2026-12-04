# Navigation helpers. Optional dependencies are checked at invocation time.

function __fish_require_fzf --argument-names caller
    if not command -q fzf
        printf "%s: fzf is not installed\\n" "$caller" >&2
        return 127
    end
end

# Expand rmdir to the real rm command and force recursive removal.
abbr --add rmdir 'command rm -rf'

function mkcd --description "Create a directory and enter it"
    if test (count $argv) -eq 0
        printf "Usage: mkcd <directory>\\n" >&2
        return 2
    end

    set -l directory (string join " " -- $argv)
    command mkdir -p -- "$directory"; and cd -- "$directory"
end

function croot --description "Jump to the current Git repository root"
    if not command -q git
        printf "croot: git is not installed\\n" >&2
        return 127
    end

    set -l root (command git rev-parse --show-toplevel 2>/dev/null)
    or begin
        printf "croot: not inside a Git repository\\n" >&2
        return 1
    end

    cd -- "$root"
end

function fcd --description "Choose a known directory with fzf"
    __fish_require_fzf fcd; or return $status
    if not command -q zoxide
        printf "fcd: zoxide is not installed\\n" >&2
        return 127
    end

    set -l preview_window right,45%,border-left
    if set -q TERMUX_VERSION; or string match -q '*com.termux/files/usr' -- "$PREFIX"
        set preview_window down,40%,border-top
    end

    set -l directory (command zoxide query --list | command fzf \\
        --prompt="jump > " \\
        --height=70% \\
        --preview-window="$preview_window" \\
        --preview="lsd --tree --depth 2 --color=always {} 2>/dev/null || find {} -maxdepth 2 -print 2>/dev/null | head -80")
    or return

    if test -n "$directory"
        cd -- "$directory"
    end
end

function __fish_project_directories --argument-names root
    set -l directories
    if command -q fd
        set directories (command fd --type d --hidden --exclude .git --exclude node_modules --exclude .cache --exclude target --exclude dist --exclude build --max-depth 5 . "$root")
    else
        set directories (command find "$root" -mindepth 1 -maxdepth 5 -type d \\
            -not -path '*/.git/*' -not -path '*/node_modules/*' -not -path '*/.cache/*' \\
            -not -path '*/target/*' -not -path '*/dist/*' -not -path '*/build/*')
    end

    # Prefer directories that actually look like project roots. If this folder
    # has no recognizable project markers, fall back to all discovered dirs.
    set -l projects
    for directory in $directories
        for marker in .git CMakeLists.txt Makefile meson.build Cargo.toml \\
                package.json pyproject.toml setup.py go.mod build.zig
            if test -e "$directory/$marker"
                set -a projects "$directory"
                break
            end
        end
    end

    if test (count $projects) -gt 0
        printf '%s\\n' $projects
    else
        printf '%s\\n' $directories
    end
end

function cproj --description "Fuzzy-select a project directory"
    __fish_require_fzf cproj; or return $status

    set -l root "$PROJECTS_DIR"
    if test -z "$root"
        set root "$HOME/Projects"
    end
    if not test -d "$root"
        printf "cproj: project directory not found: %s\\n" "$root" >&2
        return 1
    end

    set -l preview_window right,45%,border-left
    if set -q TERMUX_VERSION; or string match -q '*com.termux/files/usr' -- "$PREFIX"
        set preview_window down,40%,border-top
    end

    set -l directories (__fish_project_directories "$root")
    if test (count $directories) -eq 0
        printf "cproj: no project directories found under %s\\n" "$root"
        return 1
    end

    set -l directory (printf "%s\\n" $directories | command fzf \\
        --prompt="project > " \\
        --height=75% \\
        --preview-window="$preview_window" \\
        --preview="lsd --tree --depth 2 --color=always {} 2>/dev/null || find {} -maxdepth 2 -print 2>/dev/null | head -80")
    or return

    if test -n "$directory"
        cd -- "$directory"
    end
end

function fopen --description "Fuzzy-find a file and open it in Neovim"
    __fish_require_fzf fopen; or return $status
    if not command -q nvim
        printf "fopen: nvim is not installed\\n" >&2
        return 127
    end

    set -l root .
    if test (count $argv) -gt 1
        printf "Usage: fopen [directory]\\n" >&2
        return 2
    else if test (count $argv) -eq 1
        set root "$argv[1]"
    end
    if not test -d "$root"
        printf "fopen: directory not found: %s\\n" "$root" >&2
        return 1
    end

    set -l preview_window right,50%,border-left
    if set -q TERMUX_VERSION; or string match -q '*com.termux/files/usr' -- "$PREFIX"
        set preview_window down,40%,border-top
    end

    set -l files
    if command -q fd
        set files (command fd --type f --hidden --exclude .git . "$root")
    else if command -q rg
        set files (command rg --files --hidden -g '!.git' "$root")
    else
        set files (command find "$root" -type f -not -path '*/.git/*')
    end
    if test (count $files) -eq 0
        printf "fopen: no files found under %s\\n" "$root"
        return 1
    end

    set -l file (printf "%s\\n" $files | command fzf \\
        --prompt="open > " \\
        --height=80% \\
        --preview-window="$preview_window" \\
        --preview="bat --style=numbers --color=always --line-range=:300 {} 2>/dev/null || sed -n '1,200p' {}")
    or return

    if test -n "$file"
        command nvim -- "$file"
    end
end

# A familiar shortcut for the Termux file-browser workflow.
function tfiles --description "Fuzzy-find a file and open it in Neovim"
    fopen $argv
end
