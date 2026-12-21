#!/bin/sh
# Packages the addon folders into dist/<zip>-<version>.zip: the folders at the top of the zip, forward-slash paths,
# and the GPL text in each folder as COPYING when it has none of its own.
# Usage: tools/package.sh <version> <zip name> <folder>...
set -eu
version=${1:?usage: tools/package.sh <version> <zip name> <folder>...}
name=${2:?usage: tools/package.sh <version> <zip name> <folder>...}
shift 2
rm -rf dist build/stage && mkdir -p dist build/stage
for f in "$@"; do
    test -f "$f/$f.toc" || { echo "missing $f/$f.toc" >&2; exit 1; }
    cp -R "$f" "build/stage/$f"
    test -f "build/stage/$f/COPYING" || cp LICENSE "build/stage/$f/COPYING"
done
(cd build/stage && zip -qrX "../../dist/$name-$version.zip" "$@")
echo "dist/$name-$version.zip"
