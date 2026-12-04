# Native package-manager abbreviations. Register only commands available on this platform.

if command -q pkg
    abbr --add pki 'pkg install'
    abbr --add pkr 'pkg uninstall'
    abbr --add pks 'pkg search'
    abbr --add pku 'pkg update'
    abbr --add pkup 'pkg upgrade'
    abbr --add pkl 'pkg list-installed'
    abbr --add pkinfo 'pkg show'
    abbr --add pkc 'pkg clean'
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
