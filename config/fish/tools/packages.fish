# Termux package-manager abbreviations.
# Keep pkg shortcuts limited to Termux; apt shortcuts work wherever apt exists.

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
