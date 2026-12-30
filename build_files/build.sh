#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Enable COPRs used on the host system
dnf5 -y copr enable che/nerd-fonts
dnf5 -y copr enable scottames/ghostty
dnf5 -y copr enable ycollet/audinux

### Install limusic local RPM (GitHub release asset, pinned version)
dnf5 install -y mpv-libs
dnf5 install -y /ctx/build_files/rpms/limusic-2.0.1-1.x86_64.rpm

### Install layered packages (from rpm-ostree requested-packages)
dnf5 install -y \
    dbus-x11 \
    gh \
    ghostty \
    iwd \
    libayatana-appindicator-gtk3 \
    libgda \
    libgda-sqlite \
    tigervnc-server-minimal \
    xfce4-panel \
    xfce4-session \
    xfce4-settings \
    xfdesktop \
    xfwm4 \
    xorg-x11-xauth

### Disable COPRs so they don't end up enabled on the final image
dnf5 -y copr disable che/nerd-fonts
dnf5 -y copr disable scottames/ghostty
dnf5 -y copr disable ycollet/audinux

#### Example for enabling a System Unit File

systemctl enable podman.socket