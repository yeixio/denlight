#!/bin/sh
# Adds copies of the release files under their names from before the project
# was renamed from Matinee, so servers and Windows tray apps that old can
# update into Denlight:
#   denlight_<v>_<os>_<arch>.tar.gz -> matinee_<v>_<os>_<arch>.tar.gz, whose
#     binary is named matinee, as the old updater (internal/update) unpacks
#   Denlight-Setup-<arch>.exe -> Matinee-Setup-<arch>.exe (cmd/denlight-tray)
# Usage: scripts/release-old-names.sh dist
set -eu
dist=${1:?give the folder with the release files}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for f in "$dist"/denlight_*.tar.gz; do
	[ -e "$f" ] || continue
	base=$(basename "$f" .tar.gz)
	old=matinee_${base#denlight_}
	rm -rf "$work/x" && mkdir -p "$work/x"
	tar -C "$work/x" -xzf "$f"
	mv "$work/x/$base" "$work/x/$old"
	mv "$work/x/$old/denlight" "$work/x/$old/matinee"
	tar -C "$work/x" -czf "$dist/$old.tar.gz" "$old"
done
for f in "$dist"/Denlight-Setup-*.exe; do
	[ -e "$f" ] || continue
	cp "$f" "$dist/Matinee-${f##*/Denlight-}"
done
ls "$dist" | grep -i '^matinee' || true
