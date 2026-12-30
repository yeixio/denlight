#!/usr/bin/env bash
# Installs Denlight from the apt and dnf repositories the way the README says
# to, in fresh Debian, Ubuntu and Fedora containers, then starts it and
# checks /healthz. The repositories must be signed: apt and dnf check them
# against denlight.asc, never with trusted=yes or gpgcheck=0.
#
#   scripts/test-packages.sh          signs repositories built from dist/
#                                     with a key made for the test
#   scripts/test-packages.sh <dir>    tests repositories already built and
#                                     signed, such as the release's dist/packages
#
# DOCKER_TEST_ARGS adds docker run options, such as a proxy for the mirrors.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
server=""
cleanup() {
  [ -z "$server" ] || kill "$server" 2>/dev/null || true
  rm -rf "$work"
}
trap cleanup EXIT

if [ $# -ge 1 ]; then
  repo="$(cd "$1" && pwd)"
else
  export GNUPGHOME="$work/gnupg"
  mkdir -m 700 "$GNUPGHOME"
  gpg --batch --quiet --pinentry-mode loopback --passphrase test \
    --quick-generate-key "Denlight package test <test@denlight.invalid>" rsa3072 sign 1d
  key="$(gpg --batch --pinentry-mode loopback --passphrase test --armor --export-secret-keys)"
  unset GNUPGHOME
  repo="$work/packages"
  PACKAGE_SIGNING_KEY="$key" PACKAGE_SIGNING_PASSPHRASE=test "$ROOT/scripts/package-repos.sh" "$repo"
fi
for f in denlight.asc apt/dists/stable/InRelease rpm/repodata/repomd.xml.asc; do
  [ -s "$repo/$f" ] || { echo "The repository has no $f: it isn't signed." >&2; exit 1; }
done

port="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')"
url="http://127.0.0.1:$port"
# A free port for the installed server too: the containers share the host's
# network, and 7199 can already be taken on the runner.
app="$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')"
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$repo" >/dev/null 2>&1 &
server=$!
sleep 1

# Starts the installed server as the service would, and waits for /healthz.
check='
  test -f /etc/denlight/denlight.env
  getent passwd denlight >/dev/null
  # The update helper (Settings → Updates) finds nothing newer than what it just installed.
  test -f /usr/lib/systemd/system/denlight-update.path
  test -d /var/lib/denlight/update
  /usr/lib/denlight/update.sh
  grep -q "result: unchanged" /var/log/denlight-update.log || { cat /var/log/denlight-update.log; exit 1; }
  runuser -u denlight -- env DENLIGHT_DATA_DIR=/var/lib/denlight DENLIGHT_ADDR=127.0.0.1:$app /usr/bin/denlight >/tmp/denlight.log 2>&1 &
  for i in $(seq 1 30); do
    if curl -fsS http://127.0.0.1:$app/healthz >/dev/null 2>&1; then echo "denlight is up"; exit 0; fi
    sleep 1
  done
  cat /tmp/denlight.log
  exit 1
'
check="${check//\$app/$app}"

for image in ${APT_TEST_IMAGES:-debian:12 ubuntu:24.04}; do
  echo "== apt on $image"
  docker run --rm --network host ${DOCKER_TEST_ARGS:-} "$image" bash -euo pipefail -c "
    apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl ca-certificates >/dev/null
    install -d -m 0755 /etc/apt/keyrings
    curl -fsSL $url/denlight.asc -o /etc/apt/keyrings/denlight.asc
    echo 'deb [signed-by=/etc/apt/keyrings/denlight.asc] $url/apt stable main' > /etc/apt/sources.list.d/denlight.list
    apt-get update 2>&1 | tee /tmp/update.log
    if grep -Eq '^(W|E|Err):' /tmp/update.log; then echo 'apt-get update warned or failed.' >&2; exit 1; fi
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq denlight >/dev/null
    $check
  "
done

for image in ${DNF_TEST_IMAGES:-fedora:latest}; do
  echo "== dnf on $image"
  docker run --rm --network host ${DOCKER_TEST_ARGS:-} "$image" bash -euo pipefail -c "
    curl -fsSL $url/denlight.repo | sed 's|https://[^ ]*/packages|$url|' > /etc/yum.repos.d/denlight.repo
    cat /etc/yum.repos.d/denlight.repo
    # gpgcheck=1: dnf refuses a package that isn't signed with denlight.asc.
    dnf install -y -q denlight util-linux
    $check
  "
done
echo "apt and dnf install Denlight from the signed repositories, and it starts."
