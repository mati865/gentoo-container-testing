X= ; CC=gcc CXX=g++ emerge $X
emerge texlive neovim gimp kcachegrind libreoffice gimp inkscape
USE="server screencast gdk-pixbuf" emerge gnome
emerge --emptytree @installed -a
emerge --update --deep --newuse @world
