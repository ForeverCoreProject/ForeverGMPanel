# ForeverGMPanel

A Game Master window: players, items, creatures, teleports, server and bots (`/fgm`). A World of Warcraft addon for the WoW Forever client (interface 16001), installed and
updated by the TrinityForeverCore launcher's Addons tab.

- **Folders:** `ForeverGMPanel`, which go in the game's `Interface/AddOns`.
- **By:** Tempritscher.
- **Source:** Karrz's WoW Forever Bots tree ([Karrz1/ForeverCore](https://github.com/Karrz1/ForeverCore), branch
  `forever-bots`, `src/modules/PlayerbotV2/Addon`). [`UPSTREAM`](UPSTREAM) records the commit it was last synced
  to. It was split out of `blairham/ForeverAddons`, where each addon used to share one repository.

## Using it

- **Changing it:** edit the addon folder, open a PR, merge, then tag `vX.Y.Z`. `release.yml` publishes the zip and a
  `release.json`; the website picks it up on its next sync.
- `make check` packages the addon into `dist/` and checks the zip the way the launcher's website reads it
  (forward-slash paths, the expected folders, interface 16001, the GPL text).
- **Taking upstream's changes:** `make sync REF=forever-bots` (or a commit) merges what changed upstream since the last
  sync, three-way, keeping our edits; conflicts are left marked in the files. Review, commit, tag.

## License and credits

GPL-2.0-or-later, like the tree it comes from ([`LICENSE`](LICENSE); the tree's `NOTICE.md` has the full credits).
WoW Forever Bots is by Karrz (Karrz1). Report bugs in this repository's issues.
