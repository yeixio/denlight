#!/bin/sh
set -e
# The package was called matinee before the project was renamed. Its server
# stops for good, and its user, data and settings carry over once: the user
# is renamed (so its files keep their owner), /var/lib/matinee moves (the
# database keeps its matinee.db name, which the server still opens), and
# /etc/matinee/matinee.env is copied, since the server reads its MATINEE_
# names too. Drop this once few installs are that old (planned for mid-2027).
if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
  if systemctl is-enabled --quiet matinee-update.path 2>/dev/null; then was_updating=1; fi
  systemctl disable --now matinee-update.path matinee.service >/dev/null 2>&1 || true
fi
if getent passwd matinee >/dev/null 2>&1 && ! getent passwd denlight >/dev/null 2>&1; then
  usermod -l denlight -d /var/lib/denlight matinee
  if getent group matinee >/dev/null 2>&1 && ! getent group denlight >/dev/null 2>&1; then
    groupmod -n denlight matinee
  fi
fi
if [ -d /var/lib/matinee ] && [ ! -e /var/lib/denlight ]; then
  mv /var/lib/matinee /var/lib/denlight
fi
if [ -f /etc/matinee/matinee.env ] && [ ! -e /etc/denlight/.from-matinee ]; then
  install -d /etc/denlight
  cp -p /etc/matinee/matinee.env /etc/denlight/denlight.env
  : > /etc/denlight/.from-matinee
fi
if ! getent passwd denlight >/dev/null 2>&1; then
  useradd --system --user-group --home-dir /var/lib/denlight --shell /usr/sbin/nologin denlight
fi
# Hardware transcoding opens the GPU's render device (/dev/dri/renderD*),
# which the render group (video on older systems) may use (#8). Only groups
# this system has.
for group in render video; do
  if getent group "$group" >/dev/null 2>&1; then
    usermod -a -G "$group" denlight || true
  fi
done
install -d -m 0750 -o denlight -g denlight /var/lib/denlight
# Where the server asks denlight-update.path to install an update.
install -d -m 0750 -o denlight -g denlight /var/lib/denlight/update
if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
  systemctl daemon-reload || true
  systemctl enable denlight.service || true
  # Lets admins install updates from Settings → Updates. Only on a first
  # install (deb: configure with no old version, rpm: 1), so an admin who
  # turned it off keeps it off through upgrades.
  if { [ "$1" = configure ] && [ -z "$2" ]; } || [ "$1" = 1 ]; then
    if [ -n "${was_updating:-}" ] || ! [ -e /etc/denlight/.from-matinee ]; then
      systemctl enable denlight-update.path || true
    fi
  fi
  if systemctl is-enabled --quiet denlight-update.path 2>/dev/null; then
    systemctl start denlight-update.path || true
  fi
  systemctl restart denlight.service || true
  echo "Denlight is running. Open http://$(hostname):7171 to set it up."
fi
