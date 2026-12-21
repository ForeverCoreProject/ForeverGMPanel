# AGENTS.md — addon-forever-gm-panel

Our copy of the ForeverGMPanel addon (`ForeverGMPanel`), forked from Karrz's bot tree (Karrz1/ForeverCore `forever-bots`,
`src/modules/PlayerbotV2/Addon`) and packaged for the TrinityForeverCore launcher. The cross-tree agreements in
`~/Developer/github.com/blairham/AGENTS.md` apply; this file adds what is specific to this repository.

## Quick reference

| Target | Does |
|---|---|
| `make package` | `dist/ForeverGMPanel-<version>.zip` from the addon folders |
| `make check` | package, then `tools/check.sh`: what the launcher's website will accept |
| `make sync REF=<ref>` | merge upstream's changes since `REF` in `UPSTREAM` (three-way), then bump `REF` |
| `make clean` | remove `dist/` and `build/` |

## Rules

- **The addon folders are the source of truth and ours to edit.** Keep the original authors' credits in each TOC and
  README, and note our changes in the addon's own changelog if it has one.
- **Upstream changes come in by `make sync`, never by copying folders over.** `tools/sync.sh` applies upstream's diff
  with `git apply --3way`, so our edits survive and overlapping edits stop as conflict markers. Commit the sync (with
  the `UPSTREAM` bump) as its own commit, separate from our edits.
- Don't reformat upstream's files (whitespace, line endings, renames): every byte changed needlessly is a future sync
  conflict. That is why the whitespace hooks and misspell skip the addon folders.
- A fix worth having upstream can still go to Karrz1/ForeverCore, but only with Blair's go-ahead, since it goes out
  under his name.
- Every TOC must keep `## Interface:` listing 16001; `make check` fails otherwise.

## CI and release

- `.github/workflows/ci.yml` runs `make check` on every push and PR.
- **Releasing is a `vX.Y.Z` tag** (the first is `v0.0.0`). `release.yml` runs `make check` at the tag's version and
  publishes `ForeverGMPanel-<version>.zip` with a `release.json` marking it as the WoW Forever (interface 16001) build. The
  launcher's Addons tab finds it because the website lists `TrinityForeverCore/addon-forever-gm-panel` in its `sources.json`.
