#!/bin/bash

set -ouex pipefail

# Copy the contents of system_files/ of the git repo to /
cp -avf "/ctx/system_files"/. /

### Enable COPRs used on the host system
dnf5 -y copr enable che/nerd-fonts
dnf5 -y copr enable scottames/ghostty
dnf5 -y copr enable ycollet/audinux

### Install limusic from the latest GitHub release asset (x86_64 RPM)
dnf5 install -y mpv-libs
# api.github.com is intermittently unreachable/rate-limited from the runner; retry a few times
LIMUSIC_URL=""
for i in 1 2 3 4 5; do
    LIMUSIC_URL=$(curl -fsSL --retry 3 https://api.github.com/repos/SimoHypers/limusic/releases/latest \
        | grep -oE '"browser_download_url": *"[^"]*x86_64\.rpm"' \
        | cut -d'"' -f4) && [ -n "$LIMUSIC_URL" ] && break
    echo "limusic release lookup attempt $i failed, retrying..." >&2
    sleep 15
done
[ -n "$LIMUSIC_URL" ] || { echo "ERROR: no x86_64.rpm asset on latest limusic release" >&2; exit 1; }
echo "Installing limusic from ${LIMUSIC_URL}"
curl -fsSL -o /tmp/limusic.rpm "$LIMUSIC_URL"
dnf5 install -y /tmp/limusic.rpm
rm -f /tmp/limusic.rpm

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