#!/bin/sh
# Checks a packaged zip the way the launcher's website reads it: relative forward-slash paths with no "..", exactly
# the expected top folders, and in each folder a TOC listing interface 16001 and the GPL text as COPYING.
# Usage: tools/check.sh <zip> <folder>...
set -eu
zip=${1:?usage: tools/check.sh <zip> <folder>...}
shift
fail=0
problem() { echo "FAIL: $zip: $*"; fail=1; }
names=$(unzip -Z1 "$zip")
printf '%s\n' "$names" | grep -E '\\|^/|(^|/)\.\.(/|$)' | while read -r n; do echo "FAIL: $zip: unsafe path $n"; done | grep . && fail=1
tops=$(printf '%s\n' "$names" | cut -d/ -f1 | sort -u | tr '\n' ' ')
want=$(printf '%s\n' "$@" | sort -u | tr '\n' ' ')
[ "$tops" = "$want" ] || problem "top folders '$tops', want '$want'"
for f in "$@"; do
    printf '%s\n' "$names" | grep -qx "$f/$f.toc" || { problem "no $f/$f.toc"; continue; }
    unzip -p "$zip" "$f/$f.toc" | grep -E '^## Interface:' | grep -qw 16001 || problem "$f/$f.toc does not list interface 16001"
    printf '%s\n' "$names" | grep -qx "$f/COPYING" || problem "no $f/COPYING"
done
[ "$fail" = 0 ] && echo "$zip: ok"
exit "$fail"
