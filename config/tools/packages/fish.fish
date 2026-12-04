# Native package-manager abbreviations. Register only commands available on this platform.

if command -q pkg
    set -l __pkg_command "pkg"
    if not set -q TERMUX_VERSION; and test (uname -s) = FreeBSD; and test (id -u) -ne 0
        if command -q doas
            set __pkg_command "doas pkg"
        else if command -q sudo
            set __pkg_command "sudo pkg"
        end
    end

    abbr --add pki "$__pkg_command install"
    abbr --add pkr "$__pkg_command uninstall"
    abbr --add pks 'pkg search'
    abbr --add pku "$__pkg_command update"
    abbr --add pkup "$__pkg_command upgrade"
    abbr --add pkl 'pkg list-installed'
    abbr --add pkinfo 'pkg show'
    abbr --add pkc "$__pkg_command clean"
    set -e __pkg_command
end

if set -q TERMUX_VERSION
    abbr --add pud 'pkg update'
    abbr --add pul 'apt list --upgradable'
    abbr --add pug 'pkg upgrade -y'
end

if command -q pacman
    abbr --add paci 'sudo pacman -S'
    abbr --add pacr 'sudo pacman -Rns'
    abbr --add pacs 'pacman -Ss'
    abbr --add pacu 'sudo pacman -Syu'
    abbr --add paclist 'pacman -Qe'
    abbr --add pacinfo 'pacman -Si'
end

if command -q apt
    abbr --add apti 'apt install'
    abbr --add aptr 'apt remove'
    abbr --add aptp 'apt purge'
    abbr --add apts 'apt search'
    abbr --add aptu 'apt update'
    abbr --add aptup 'apt upgrade'
    abbr --add aptl 'apt list --installed'
    abbr --add aptshow 'apt show'
end
