# AGENTS.md — ForeverGMPanel

A GM addon for TrinityCore (ForeverCore, the WoW: Forever client, Classic 1.60.1, `## Interface: 16001`), written
in Lua against the WoW client API. It was called Overseer up to 0.2.1. The cross-tree agreements in
`~/Developer/github.com/blairham/AGENTS.md` apply; this file adds what is specific to this repo.

## Quick reference

| Target | Does |
|---|---|
| `make test` | headless tests: `lua tests/run.lua .` |
| `make check` | same as test (what CI would run) |
| `make install WOW_ADDONS=...` | symlink this checkout into the game's AddOns folder |
| `make package` | `dist/ForeverGMPanel-<version>.zip` |
| `make clean` | remove `dist/` |
| `make data` | regenerate `Data/*.lua` (`tools/gendata.py`; needs the kind cluster's world DB and the client's DB2 files) |

There is no lint target, by the tree-wide rule.

## Layout

Load order is `ForeverGMPanel.toc`. The global table is `ForeverGMPanel` (`local O = ForeverGMPanel` in every file).

- `Core/Init.lua`: namespace, game events (`O:On`), the addon's message bus (`O:Listen` / `O:Fire`), saved-variable
  defaults, `O:Module`, and the `/fgm` slash command.
- `Core/Palette.lua`, `Core/Style.lua`: colors, fonts, nine- and three-slice art. Third-party (MIT); see `NOTICE.md`.
- `Core/Transport.lua`: **how commands reach the server.** TrinityCore's `AddonChannelCommandHandler`, prefix
  `TrinityCore`, `i<echo><cmd>` out and `a/m/o/f<echo>` back; a probe at login, a rate limit, timeouts, and the chat
  fallback. Read its header before touching it.
- `Core/Catalog.lua`: **every action as data.** A new action is usually a new table row, not new UI code.
- `Core/Items.lua`: item and item-set lookup (parsing the server's lines) and the gift commands.
- `Core/Tickets.lua`: bug, complaint and suggestion tickets: parsing the list, view and the GM broadcasts, read
  marks, polling. The ticket strings are ForeverCore's `trinity_string` 2003-2028 (world database); its header
  quotes them.
- `Core/State.lua`: the GM toggles as last set (the server has no "tell me my toggles" command).
- `Core/Spawns.lua`: creature and object lookup (parsing the server's lines) and an object's model: `gobject info`'s
  DisplayID through `O.Data.objectModels`.
- `Core/Picks.lua` + `UI/Picker.lua`: the spell, skill and profession pickers a catalog field asks for with `picker =`.
- `Core/Favorites.lua`: starred players, items, creatures, objects and places (`ForeverGMPanelDB.favorites[kind]`).
- `Core/Log.lua`: the command log. `Core/Boot.lua`: runs every module's `Init` at `ADDON_LOADED`.
- `UI/Widgets.lua`: the widget kit. `UI/Rooms.lua`: rooms and entries. `UI/ActionList.lua`: catalog actions drawn
  as cards. `UI/Window.lua`, `UI/Bar.lua`, `UI/Minimap.lua`. `UI/Shots.lua`: `/fgm shots`, the screenshot tour behind
  `docs/screenshots/`.
- `Screens/*.lua`: custom screens (Desk, Tickets, Console, Gift, Builder pickers, Favorites, Search, Settings), registered with `UI:Screen`.
- `tests/wow.lua`: the stubbed client. `tests/run.lua`: the tests.
- `Data/*.lua`: **generated** by `tools/gendata.py` (with `tools/db2.py`, a WDC5 reader) from the world database
  (read-only SELECTs) and the client's DB2 files; never edit by hand, run `make data`. Class trainer spells, skills,
  and object display -> model FileDataID.

## Conventions

- **Every command and argument order is checked against ForeverCore's `src/server/scripts/Commands/cs_*.cpp`**
  before it goes in the catalog. Hand-parsed handlers (`char const* args`) are where orders and required arguments
  hide. Note what needs a target (`target = "player"|"creature"|"object"`) on the action.
- Lua 5.1 only (the client's). Avoid `goto`, integer division, `//`, and `global` as a name. The tests run on any
  Lua 5.1+.
- US English in code, comments and the interface. Short, plain labels that say what happens ("Summon to me", not
  "Summon").
- **License: GPL-2.0-or-later** (`LICENSE`; notices in `NOTICE.md`). Code from Tempritscher's original ForeverGM Panel
  (GPL-2.0-or-later) may be ported in: keep its authors' credit in `NOTICE.md` and the TOC's `X-Credits`. GMGenie is
  GPLv3-only: copying from it would make the whole addon GPLv3, so it stays a feature list unless that is decided.
  Anything MIT or other GPL-compatible can come in with its notice added to `NOTICE.md`.
- Saved state is in `ForeverGMPanelDB`; new keys get a default in `O.DEFAULTS`.

## Testing

- `make test` before every commit; add a test with every catalog row, parser or transport change.
- The stubbed frames make unknown capitalized methods no-ops, so the tests catch ForeverGMPanel's own mistakes, not
  misuse of the real widget API. Visual work still needs the client.
- When a test is added for a fix, break the fix and watch the test fail before trusting it.

## CI and release

- `.github/workflows/ci.yml` runs `make test` under Lua 5.1 (the game's version) on every push and PR.
- **Releasing is release-please's.** Every push to `main` updates one standing pull request, `chore(main): release
  X.Y.Z`, with the bump and the CHANGELOG.md section worked out from the Conventional Commit subjects since the last
  release. **Merging it is the release, and only Blair merges it**: release-please tags `vX.Y.Z`, creates the GitHub
  release, and calls `release.yml`, which stamps the version into the TOC, runs `make package` and attaches
  `ForeverGMPanel-<version>.zip` and a `release.json` marking it as the WoW Forever (interface 16001) build. The launcher's
  Addons tab finds it because the website lists this repository in its `sources.json` and reads the latest release.
  A hand-pushed tag releases nothing.
- **PR titles are Conventional Commits** (`pr-title.yml` checks them): `feat(scope): …` is a minor bump while below
  1.0, `fix: …` a patch, `feat!: …` breaking; `docs`/`ci`/`build`/`refactor`/`test`/`chore`/`style` are left out of the
  changelog. The squash commit takes the PR title. A commit that reached `main` with another subject can be named for
  release-please by a `BEGIN_COMMIT_OVERRIDE` … `END_COMMIT_OVERRIDE` block in its merged PR's body (messages
  separated by a blank line; never write the opening marker anywhere else in a body).
- Release-please runs as the `blairham-release` GitHub App: `RELEASE_APP_CLIENT_ID` (variable) and
  `RELEASE_APP_PRIVATE_KEY` (secret), so its pull request triggers the checks.
