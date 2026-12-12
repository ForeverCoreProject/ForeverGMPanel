# Overseer

Game master tools for TrinityCore servers, built for [ForeverCore](https://github.com/blairham/ForeverCore) and the
WoW: Forever client (Classic 1.60.1, `## Interface: 16001`). It has the wood, parchment and gold look of
[GuildOS](https://github.com/danielcosta42/guildos).

**Find the thing, then act on it.** Overseer is organized around what you want to do, not around command names:
pick a player, an item, a place or a creature, and the actions that make sense for it are right there. Every button
shows the exact `.command` it sends, so you also learn the commands as you go.

## What's in it

| Room | What it's for |
|---|---|
| **Desk** | Connection status, quick toggles (GM, visible, fly, god, whispers, cooldowns), shortcuts, recent commands, and **Tickets**: bug, complaint and suggestion tickets with unread marks, sorting, assign, comment, close and the player's card, kept current as any GM changes them |
| **Players** | The player card: one name at the top, then go to, summon, revive, freeze, info, level, money, rename, resets, and finding alts by account, IP or email |
| **Items** | **Gift an item**: search any item or item set, preview it (tooltip and your character wearing it), then give it to anyone, straight into their bags or by mail |
| **Travel** | Teleport yourself, a player or a group; coordinates; find and save places |
| **Builder** | Spawn, move, inspect and delete creatures and objects |
| **Moderation** | Kick, mute, ban (character or account), unban, ban history |
| **World** | Announcements, on-screen notices, game events |
| **Server** | MOTD, save, restart or shutdown with a countdown, cancel, reload data |
| **Console** | Every command run, with its full output, and a box to run any command at all |

Plus a **search** over all actions (Ctrl-F or the magnifier), a small **GM bar** for use while playing, and a
minimap button.

Destructive actions (bans, kicks, resets, deletes, shutdowns) show the exact command and wait for Yes.

## How it talks to the server

TrinityCore has a command channel for addons built in. Overseer sends each command as an addon message with a
four-character id, and the server answers with that id: acknowledged, each line of output, then ok or failed. So
every reply lands under the button that caused it, and the server checks your RBAC permissions exactly as if you
had typed the command. It needs `AddonChannel = 1` in `worldserver.conf`, which is the default.

At login Overseer pings the server. If nothing answers, it falls back to typing the commands into chat (as a
whisper to yourself, so nothing is said aloud). They still work, but their output is matched by timing.

## Install

Copy or link this folder into the game's `Interface/AddOns` as `Overseer`:

```sh
make install WOW_ADDONS="/path/to/WoW/_classic_era_/Interface/AddOns"   # a symlink to this checkout
make package                                                             # or dist/Overseer-<version>.zip
```

Then `/ov` in game.

| Command | Does |
|---|---|
| `/ov` | open or close the window |
| `/ov bar` | show or hide the GM bar |
| `/ov spy [name]` | the player card for a name, or your target |
| `/ov search <words>` | search the actions |
| `/ov run <command>` | run any GM command through Overseer |
| `/ov probe` | test the connection again |
| `/ov reset` | put the window back in the middle |

## Development

`make test` runs the headless tests: every file loads in TOC order against a stubbed WoW API, then the tests drive
the transport, the catalog, gifting and every screen. Needs `lua` (5.1 or newer). It can't stand in for the game,
so anything visual still needs a look in the client.

See [docs/DESIGN.md](docs/DESIGN.md) for the design and what comes next, and [AGENTS.md](AGENTS.md) for how
the code is laid out.

## License

MIT. The look (art, palette, style code and window layout) comes from GuildOS, MIT, (c) 2026 danielcosta42.
Fonts are under the SIL Open Font License. See [LICENSE](LICENSE).
