#!/bin/sh
# Upgrades the lusoria package when an admin asks in Settings → Updates
# (lusoria-update.path runs it, as root). It only ever upgrades lusoria,
# from the repositories this system already uses, and the package's own
# install script restarts the server. It writes only its log, never into
# the server's data directory, which the lusoria user owns.
set -u
rm -f /var/lib/lusoria/update/request
log=/var/log/lusoria-update.log
umask 022
: > "$log"
exec >> "$log" 2>&1
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) upgrading lusoria"
before=$( (dpkg-query -W -f '${Version}' lusoria || rpm -q --qf '%{VERSION}' lusoria) 2>/dev/null)
if command -v apt-get >/dev/null 2>&1; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -q &&
    apt-get install -y -q --only-upgrade -o Dpkg::Options::=--force-confold lusoria
elif command -v dnf >/dev/null 2>&1; then
  dnf -y --refresh upgrade lusoria
elif command -v yum >/dev/null 2>&1; then
  yum -y upgrade lusoria
else
  echo "no apt-get, dnf or yum here"
  false
fi
status=$?
after=$( (dpkg-query -W -f '${Version}' lusoria || rpm -q --qf '%{VERSION}' lusoria) 2>/dev/null)
if [ "$status" -ne 0 ]; then
  echo "result: failed"
elif [ "$before" = "$after" ]; then
  echo "result: unchanged"
else
  echo "upgraded $before to $after"
  echo "result: ok"
fi
