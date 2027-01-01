#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Enable COPRs used on the host system
dnf5 -y copr enable che/nerd-fonts
dnf5 -y copr enable scottames/ghostty
dnf5 -y copr enable ycollet/audinux

### Install limusic: latest release asset, resolved without api.github.com (blocked on runners)
dnf5 install -y mpv-libs
LIMUSIC_TAG=$(curl -fsSLI -o /dev/null -w '%{url_effective}' \
    https://github.com/SimoHypers/limusic/releases/latest | grep -oE 'tag/[^/]+$' | cut -d/ -f2)
[ -n "$LIMUSIC_TAG" ] || { echo "ERROR: could not resolve latest limusic release tag" >&2; exit 1; }
LIMUSIC_URL="https://github.com/SimoHypers/limusic/releases/download/${LIMUSIC_TAG}/limusic-${LIMUSIC_TAG#v}-1.x86_64.rpm"
echo "Installing limusic from ${LIMUSIC_URL}"
curl -fsSL -o /tmp/limusic.rpm "$LIMUSIC_URL"
dnf5 install -y /tmp/limusic.rpm
rm -f /tmp/limusic.rpm

### Install layered packages (from rpm-ostree requested-packages)
dnf5 install -y \
    dbus-x11 \
    dejavu-sans-fonts \
    gh \
    ghostty \
    iwd \
    libayatana-appindicator-gtk3 \
    libgda \
    libgda-sqlite \
    tigervnc-server \
    tigervnc-server-minimal \
    xdpyinfo \
    xfce4-panel \
    xfce4-session \
    xfce4-settings \
    xfce4-terminal \
    xfdesktop \
    xfwm4 \
    xorg-x11-xauth \
    xsetroot

### Disable COPRs so they don't end up enabled on the final image
dnf5 -y copr disable che/nerd-fonts
dnf5 -y copr disable scottames/ghostty
dnf5 -y copr disable ycollet/audinux

#### Example for enabling a System Unit File

systemctl enable podman.socket