FROM gentoo/stage3:amd64-desktop-systemd
RUN emerge-webrsync

# binary large packages + essential dependencies
RUN echo 'USE="-gdk-pixbuf -sysprof fontconfig webp minizip harfbuzz"' >> /etc/portage/make.conf

# Disable multilib because Wild doesn't support 32-bit
RUN mkdir -p /var/db/repos/local/{metadata,profiles/default/linux/amd64/23.0/no-multilib/gnome/systemd}
RUN echo 'gentoo:default/linux/amd64/23.0/desktop/gnome/systemd' > /var/db/repos/local/profiles/default/linux/amd64/23.0/no-multilib/gnome/systemd/parent
RUN echo 'gentoo:default/linux/amd64/23.0/no-multilib' >> /var/db/repos/local/profiles/default/linux/amd64/23.0/no-multilib/gnome/systemd/parent
RUN printf 'masters = gentoo\nprofile-formats = portage-2' >> /var/db/repos/local/metadata/layout.conf
RUN echo 'local' >> /var/db/repos/local/profiles/repo_name
RUN echo 'amd64 default/linux/amd64/23.0/no-multilib/gnome/systemd stable' > /var/db/repos/local/profiles/profiles.desc
RUN mkdir -p /etc/portage/repos.conf
RUN printf '[local]\nlocation = /var/db/repos/local' >> /etc/portage/repos.conf/local.conf
RUN eselect profile set local:default/linux/amd64/23.0/no-multilib/gnome/systemd

RUN emerge curl dev-vcs/git vim pillow
# openmp compiler-rt compiler-rt-sanitizers cmake llvm-core/clang llvm-core/llvm

RUN curl https://sh.rustup.rs -sSf | bash -s -- -y
ENV PATH="/root/.cargo/bin:${PATH}"
WORKDIR /root

RUN echo
RUN git clone https://github.com/mati865/wild-proxy.git -b wip && echo Yay2
WORKDIR /root/wild-proxy
RUN git rev-parse --short HEAD
RUN cargo b -r
RUN cp target/release/wild-proxy /usr/local/bin/
RUN ln -s wild-proxy /usr/local/bin/cc
RUN ln -s wild-proxy /usr/local/bin/c++
RUN ln -s wild-proxy /usr/local/bin/wild
RUN ln -s wild-proxy /usr/local/bin/ld.wild
RUN cc --version
COPY .bash_history /root/.bash_history

RUN echo 'CC=/usr/local/bin/cc' >> /etc/portage/make.conf
RUN echo 'CXX=/usr/local/bin/c++' >> /etc/portage/make.conf
# Retain .comment section, so we can easily verify what linked what
RUN echo 'FEATURES="nostrip"' >> /etc/portage/make.conf
# Do not inpterpose these packages
RUN mkdir -p /etc/portage/env
RUN printf 'CC=gcc\nCXX=g++' > /etc/portage/env/gcc
RUN echo "# Wild doesn't support --trace" >> /etc/portage/package.env
RUN echo "sys-apps/sandbox gcc" >> /etc/portage/package.env
RUN echo "# Wild doesn't support -r" >> /etc/portage/package.env
RUN echo "sys-libs/glibc gcc" >> /etc/portage/package.env
RUN echo "# Needs an update" >> /etc/portage/package.env
RUN echo "net-misc/networkmanager gcc" >> /etc/portage/package.env
RUN echo "# Default --gc-sections breaks configure" >> /etc/portage/package.env
RUN echo "app-text/texlive-core gcc" >> /etc/portage/package.env
RUN echo "# Painful build system" >> /etc/portage/package.env
RUN echo "dev-lang/spidermonkey gcc" >> /etc/portage/package.env

# emerge world - ~300 packages
# emerge gnome - ~400 packages
# emerge texlive neovim gimp kcachegrind libreoffice gimp inkscape - ~250 packages

# Known limitations:
#
# - spidermonkey: cannot find adequate linker
# - NetworkManager: pending `nm -D` change by Mateusz (will be fixed in the upcoming release)
# - lapack - unresolved symbol in configure checking
# - texlive-core - checking whether float word ordering is bigendian - symbol is removed due to GC (--no-gc-sections helps)
# - gcc - crates in ctor invocation, likely #588

# Random package build issues:
# - audiofile: missing --retain-symbols-file option (latest relase is 10+ years old)
# - ghc: uses --relocatable (-r) option
# - satisfier: uses -oformat
# - efivar: --no-fatal-warnings: support
