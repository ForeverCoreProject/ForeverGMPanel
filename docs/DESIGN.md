# Overseer — design

A GM addon for ForeverCore (TrinityCore fork, WoW: Forever client 1.60.1, `## Interface: 16001`),
with GuildOS's look and feel (wood / parchment / gold, rooms across the top, search bar, compact bar).

Status: **phase 1 built** (2026-12-12): the window, rooms, catalog-driven action cards, Desk, Console, Search,
Settings, the GM bar, the minimap button, and **Items > Gift an item** (lookup, preview, gift to anyone by bags or
mail, item sets). See *Built so far* at the end.

## What we start from

| Source | License | Use it for |
|---|---|---|
| [GuildOS](https://github.com/danielcosta42/guildos) 2.16.6 | MIT (© 2026 danielcosta42) | Copy the UI framework: `UI/Window.lua`, `Rooms.lua`, `Kit.lua`, `Layout.lua`, `Spacing.lua`, `SearchView.lua`, `Minimap.lua`, `Media/` art + fonts, `Locales/` pattern. Keep its LICENSE notice in ours. Already runs on the Forever client. |
| `GMGenie` (local checkout) | GPLv3 | **Feature spec**: we rebuild everything it does (see *GMGenie parity* below), in our own code. GPL covers its code, not its features; no GMGenie source, XML or textures are copied, so the addon can stay MIT. |
| ForeverCore `src/server/scripts/Commands/cs_*.cpp` | GPL-2.0 | The capability list: ~700 commands in 44 groups. The authoritative "what can a GM do". |

## Core idea: pick the thing, then the action

Nobody remembers 700 commands, and a button per command can't be navigated. So the addon is built around
**subjects** rather than commands:

1. **Find a subject**: target it in the world, click it in a list, or type in the search bar.
2. **Its card opens** with only the actions that make sense for it, grouped and ordered by how often they're used.
3. **Every action shows the exact `.command` it will run** (and logs it), so the UI also teaches the commands and
   nothing is hidden.

Subjects and their cards:

| Subject | Common actions on its card |
|---|---|
| **Player** | Teleport to / summon / freeze, whisper, view info (`.pinfo`), modify (level, money, speed, scale, faction), add item, learn / unlearn, quests, titles, reset (talents, spells, stats), mute / kick / ban, character rename / customize, send mail |
| **Creature** | Info, move here, turn, set level / faction / flags / model / emote, delete, add to formation, waypoints, set phase, spawn another, `go` to its spawn |
| **Game object** | Info, move, turn, activate, delete, spawn group |
| **Item** | Add to me / target, send by mail, item set, look up who has it (`.list item`) |
| **Spell** | Cast (self / target / dest), learn on target, aura / unaura, disable |
| **Quest** | Add / complete / remove / reward on target, objective, disable |
| **Place** | Teleport (self / group / player), save as tele, `go` coordinates / grid / zone / graveyard |
| **Account** | Info, GM level / RBAC, password, lock, ban, characters list |
| **Ticket** | Read, assign, comment, close, respond, go to the player |

## Rooms (top navigation)

Rooms are tasks. Each room has its entries down the side, as in GuildOS.

1. **Desk** (the home screen): open tickets (unread first), online players, my GM state, server uptime / players /
   MOTD, recent command log.
2. **Players**: online list with filters (zone, level, class, account), plus the player card. Offline lookup by
   name / account / IP.
3. **Builder**: spawn NPCs and objects from search, "near me" list of spawns, move / turn handles, waypoints,
   formations, spawn groups, phases. Saved "palettes" of things you spawn often.
4. **Travel**: tele list with search and favorites, saved locations, go-to by coordinates / creature / quest
   giver, recent places.
5. **Items & Rewards**: item search → add / mail, item sets, money, currency, honor, titles, mail to many.
6. **Moderation**: bans (active list, unban), mutes, kicks, account and RBAC management, IP lookups, deserter,
   character delete / restore.
7. **World**: announcements (announce / notify / gm), game events, time of day, battlefields / battlegrounds,
   instance binds and boss state, disables, AH bot.
8. **Server**: reload tables (grouped, not 106 buttons), shutdown / restart with countdown + cancel, MOTD,
   closed mode, log level, saves.
9. **Bots** (ForeverCore's PlayerbotV2): fleet reports, world bot population, log in / out, summon and level the
   fleet, delete a bot or wipe the fleet. The `.playerbot` and `.bot` commands, checked against
   `src/modules/PlayerbotV2/Commands/cs_playerbot_v2.cpp`. Added for parity with ForeverGMPanel (a feature list
   only, nothing copied: it carries no license).
10. **Dev** (hidden unless turned on): debug, mmaps, scenes, sound / movie, packet-ish tools.

## Always on hand

- **Search bar** (GuildOS's SearchView): one box over items, creatures, objects, spells, quests, tele locations,
  players, *and the actions themselves* ("ban", "fly", "reload loot"). Typing an action name jumps to it.
- **Compact GM bar** for play: GM on/off, visible, fly, god, speed slider, `.tele` back / recall,
  "target card". Draggable, like GuildOS's compact bar.
- **Command log**: every command run, its output, and a re-run button. Exportable.

## Safety and permissions

- Destructive actions (ban, delete, reset, shutdown, mass mail) open a confirm dialog that shows the exact
  command and target. Undo where the core has one (unban, character restore).
- Actions the account lacks RBAC permission for are hidden (or greyed, setting) rather than failing on click.
- Bulk actions (send to all online, reset many) preview the target list first.

## GMGenie parity (rebuilt, not copied)

Everything GMGenie 0.7.3 does, and where it lives here. Clean-room rule: write from this list and from
ForeverCore's command output, never with GMGenie's source open alongside.

| GMGenie feature | Overseer equivalent | Improvement the bridge allows |
|---|---|---|
| **HUD**: open tickets (online / offline), GM / chat / visible / whisper / fly / speed status and toggles | Desk room header + compact GM bar | State comes from the server, not from parsing toggle replies; fly is re-applied after map change |
| **Tickets**: read marking, online vs offline (offline in red, hideable), sort by id / name / created / modified / assignee, one-click assign to me, right-click assign to someone else, comments, close, delete, auto-refresh, paging | Desk → Tickets, ticket card | Server pushes ticket changes, so no polling; "who else is reading" works for every GM (GMGenie needed all GMs in one guild) and comments update live |
| **Spy** (`.pinfo` sheet): opens with a ticket, `/why name`, right-click a name; appear, summon, freeze / unfreeze, revive, rename, customize, change race / faction; other accounts and characters; current and past bans; copy the info; refresh; high latency in red | The **player card** (Players room), also opened from tickets, chat names, unit menus, `/spy` and `/why` | Structured `TARGET` / `PINFO` data instead of regex over chat text, so it doesn't break when TrinityCore changes the output format (which broke GMGenie 0.7.2) |
| **Whisper macros**: pre-written whispers | Player card → Say… ; edited in Settings | Placeholders (`{name}`, `{ticket}`, `{gm}`) |
| **Mail macros**: pre-written mails | Player card → Mail… | Can attach items and money (`.send items` / `.send money`) |
| **Discipline macros**: pre-set mutes / bans, optional server announce | Player card → Discipline… (Moderation room for the full list) | Escalation ladders (1st offense mute 15m, 2nd 1d, …) from the player's ban history |
| **Teleport macros** | Travel room favorites | Plus group / player teleport |
| **Right-click a player name** → quick commands, macros, spy | The same, via the unit and chat-name menus | Also on names in the Players list and the ticket list |
| **Clickable creature / object links** → spawn, delete, go to, list spawns | The same, plus a creature / object card from the link | Links from search results and the `NEAR` list too |
| **Clickable names in anticheat messages** → spy + go invisible + appear | Supported if ForeverCore emits anticheat notices; otherwise later | Server can send them as structured alerts |
| **Builder**: exact move and rotate in steps, spawn NPCs / objects at an offset | Builder room: step move (x / y / z / turn) for the selected spawn, spawn at an offset | `NEAR` list to choose the target spawn; undo the last spawn |
| **Spawn macros**: Lua loops calling `go(dx, dy, dz, turn, …)` (circle of chairs, spiral of torches) | Builder → Patterns: ready-made shapes (circle, line, grid, spiral, stairs) with sliders + preview count, plus an **Advanced** Lua box with a documented `step()` / `spawn()` API | Batched on the server in one request, with a cap and a confirm, instead of hundreds of chat lines |
| Settings in Blizzard interface options; default preset file for a server distribution | Settings room + `Defaults.lua` preset | — |
| Double-click title to reset window position | Kept | — |

## How the addon talks to the server

**Built-in, no server change needed.** TrinityCore already ships an addon command channel
(`AddonChannelCommandHandler` in `src/server/game/Chat/Chat.cpp`): an addon message on prefix `TrinityCore` with
text `i<echo><command>` runs the command as the sender (RBAC checked as if typed; no leading dot), and the server
replies on the same prefix with `a<echo>` (ack), `m<echo><line>` per output line, then `o<echo>` / `f<echo>`. `p<echo>`
is a ping. It is on by default (`AddonChannel = 1`). That gives every action matched output from day one.

`Core/Transport.lua` pings at login on a whisper to yourself, then guild, then party or raid (the Forever client's
targeted addon-whisper packet is one ForeverCore logs as possibly misread, so the probe does not assume it), keeps
the first that answers, rate-limits sends, and times requests out. If nothing answers it falls back to typing
`.command` as a whisper to yourself (never SAY: an unrecognized command is then not said aloud) and credits the
system messages that follow.

**But not on the Forever client, as found in game (2026-12-12):** its addon whispers never reach the server and
it often raises no `CHAT_MSG_ADDON` for whispered replies (the ForeverBots add-on documents both), so every
command fell back to chat. Overseer now runs chat-mode commands one at a time (their output is matched by
timing) and hides background output (ticket refreshes) from the chat frame. The real fix is server-side: let
`AddonChannelCommandHandler` take requests from the sender's own group/guild addon message, or a dedicated
prefix, and answer as marked system lines the addon hides, as ForeverBots does for its own prefixes.

**Still worth a ForeverCore script later**, for what no command answers cleanly: a structured online-player list,
my RBAC permission set (to hide actions I can't use), my GM toggle state, full target info, item-set pieces (the
client has no API for them), and a near-me spawn list. Those would be new `.overseer ...` commands that print
machine-readable lines over the same channel.

## Phases

1. **Skeleton**: GuildOS framework stripped of guild code, renamed, window + rooms + compact bar +
   minimap button, bridge `HELLO` / `RUN` / `PERMS`, command log.
2. **GMGenie parity, part 1**: Desk (tickets with read marking / sort / assign / comments), player card
   (spy), whisper / mail / discipline macros, name right-click menus, Travel.
3. **GMGenie parity, part 2 — Builder**: step move / turn, spawn at offset, clickable spawn links, patterns +
   advanced spawn macros, near-me, waypoints.
4. **Items, Moderation, World, Server** rooms.
5. Search over everything, palettes / favorites, polish, locales.

## Open decisions

- ~~Bridge or chat first?~~ Neither: TrinityCore's built-in addon channel (above).
- ~~Name~~: Overseer. ~~Repo~~: local `blairham/Overseer`, no GitHub remote yet.

## Built so far (phase 1)

- 88 catalog actions over 8 rooms, each checked against ForeverCore's command tables and argument parsing.
- **Gift an item** (Items room): search by name, id or shift-clicked link; results with icon and quality color;
  preview with the item's tooltip and a turnable model of you wearing it (gear); recipient by name, Me or Target;
  count with 1/5/20/stack; delivery into bags (`additem to`, recipient online) or by mail (`send items`, works
  offline). **Sets**: search with `lookup item set`, give with `additem set` (to your target, or you; the command
  takes no name). Set preview and mailing a set need the pieces, which only clients with
  `C_LootJournal.GetItemSetItems` expose; otherwise the screen says so.
- Headless tests: 663 checks, mutation-tested (a broken reply matcher, a reordered ban template and a swapped gift
  argument each fail the suite).

- **Tickets** (Desk): ForeverCore's three types (bug, complaint, suggestion) in one list or by type; unread marks
  that persist; sort by id, player, age or assignee; hide tickets other GMs hold; the message and GM comment;
  assign to me or another GM, unassign, comment, close; the player's card, go to, summon, whisper. Every GM's
  change arrives as a system broadcast and refreshes the list; new tickets are polled every minute over the addon
  channel only. Counts on the Desk entry and the GM bar. Not yet: "who else is reading" (needs GM-to-GM messages,
  so the server bridge), online/offline (the modern ticket commands don't say), deleting closed tickets.

## Next

1. In-game check on the Forever client: the look, the model preview, and which probe channel answers.
2. GMGenie parity part 1, the rest: whisper / mail / discipline macros, right-click player names in chat and unit
   menus.
3. Builder part 2: step move / turn, spawn at offset, clickable creature / object links, patterns.
4. The ForeverCore `.overseer` commands for structured data (above).
