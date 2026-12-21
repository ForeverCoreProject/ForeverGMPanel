#!/bin/sh
# Brings upstream's changes to the addon folders between the REF in UPSTREAM and <new-ref> in as a three-way merge,
# so our own edits survive: upstream's diff is applied with `git apply --3way`, and where both sides touched the same
# lines the file is left with conflict markers to resolve. On success REF in UPSTREAM is bumped to <new-ref>.
# Usage: tools/sync.sh <new-ref>     (a commit or branch of REPO, e.g. forever-bots)
set -eu
new=${1:?usage: tools/sync.sh <new-ref>}
. ./UPSTREAM
up=build/sync
rm -rf "$up" && mkdir -p "$up"
git -C "$up" init -q
git -C "$up" remote add origin "$REPO"
# Only the two trees are needed: fetch each end at depth 1, one at a time, with blobs fetched lazily.
git -C "$up" fetch -q --depth 1 --filter=blob:none origin "$new"
newsha=$(git -C "$up" rev-parse FETCH_HEAD)
git -C "$up" fetch -q --depth 1 --filter=blob:none origin "$REF"
if [ "$newsha" = "$REF" ]; then echo "already at $REF"; exit 0; fi
paths=""
for f in $FOLDERS; do paths="$paths $BASE/$f/"; done
patch=$PWD/build/sync.patch
# --relative strips $BASE so paths start at the addon folder; --binary keeps any non-text files intact.
# shellcheck disable=SC2086
git -C "$up" diff --binary --relative="$BASE/" "$REF" "$newsha" -- $paths >"$patch"
if [ ! -s "$patch" ]; then
    echo "no changes to $FOLDERS between $REF and $newsha"
else
    # shellcheck disable=SC2086
    git -C "$up" diff --stat --relative="$BASE/" "$REF" "$newsha" -- $paths
    # --3way needs upstream's preimage blobs in our object store, even for files we have edited since the last sync.
    # shellcheck disable=SC2086
    git -C "$up" diff --name-only --relative="$BASE/" "$REF" "$newsha" -- $paths | while read -r f; do
        b=$(git -C "$up" rev-parse -q --verify "$REF:$BASE/$f" 2>/dev/null) || continue
        git -C "$up" cat-file blob "$b" | git hash-object -w --stdin >/dev/null
    done
    if ! git apply --3way "$patch"; then
        echo "sync: conflicts above; resolve them (git status lists the files), then set REF=$newsha in UPSTREAM" >&2
        exit 1
    fi
fi
sed -i.bak "s/^REF=.*/REF=$newsha/" UPSTREAM && rm -f UPSTREAM.bak
echo "synced to $newsha; review with git diff, then commit"
