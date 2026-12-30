#!/bin/sh
# Adds copies of the release files under their names from before the project
# was renamed from Matinee, so servers and Windows tray apps that old can
# update into Lusoria:
#   lusoria_<v>_<os>_<arch>.tar.gz -> matinee_<v>_<os>_<arch>.tar.gz, whose
#     binary is named matinee, as the old updater (internal/update) unpacks
#   Lusoria-Setup-<arch>.exe -> Matinee-Setup-<arch>.exe (cmd/lusoria-tray)
# Usage: scripts/release-old-names.sh dist
set -eu
dist=${1:?give the folder with the release files}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for f in "$dist"/lusoria_*.tar.gz; do
	[ -e "$f" ] || continue
	base=$(basename "$f" .tar.gz)
	old=matinee_${base#lusoria_}
	rm -rf "$work/x" && mkdir -p "$work/x"
	tar -C "$work/x" -xzf "$f"
	mv "$work/x/$base" "$work/x/$old"
	mv "$work/x/$old/lusoria" "$work/x/$old/matinee"
	tar -C "$work/x" -czf "$dist/$old.tar.gz" "$old"
done
for f in "$dist"/Lusoria-Setup-*.exe; do
	[ -e "$f" ] || continue
	cp "$f" "$dist/Matinee-${f##*/Lusoria-}"
done
ls "$dist" | grep -i '^matinee' || true
