# Parity with the original ForeverGM Panel

What Tempritscher's ForeverGM Panel 1.3.0 (A) does that this addon, as Overseer 0.2.1 (B), did not: the list
to port from now that this addon has taken its name and license. Written 2026-12-21.

A = `ForeverGMPanel/ForeverGMPanel/` (Tempritscher). B = this repository.
I checked every gap against `Core/Catalog.lua`, `Screens/*.lua`, `UI/*.lua` and `Core/*.lua`, not only B's README.

## Bottom line

B already sends **almost every GM command A sends**. Only a handful of A's command strings have no B row, and
each of those is a variant or a composite: `.unlearn <id> all`, `.go xyz … <o>`, batches of `.learn`, and
`.gm visible` / `.gm chat` with no argument used as state queries. What B lacks is A's **workflows**:

- A turns server output (`.npc near`, `.gobject near`, `.gobject target`, `.gobject add`, `.lookup tele`,
  `.lookup event`, `.lookup spell`, `.gps`) into lists you can click, and remembers the selected spawn GUID.
  B shows that output as text on the action card, so the GM has to type spawn ids or event ids back in.
- A has curated quick picks and composite actions: festivals, capitals and Forever zones, profession
  "max out", "learn all class spells", level, gold, mute and ban presets.
- A has 11 translations. B has no localization mechanism.

Counts: **27 gaps** (8 high, 11 medium, 8 low). Of these, 9 can be plain or near-plain Catalog rows, 9 need a
new or extended Screen, and 9 need a Core/UI change.

---

## Gaps, ranked by value to a GM

Legend for "Fit in B": **Row** = a new Catalog row (or a tweak to one), **Screen** = a new or extended
`Screens/*.lua`, **Core** = `Core/*.lua` or `UI/*.lua`.

### High value

| # | Area | Gap | A: commands, and where | Fit in B |
|---|---|---|---|---|
| H1 | Objects | **Placed-object workflow with no typed GUID.** "Select Nearest Object" sends `.gobject target` and parses the reply. "Near Me" sends `.gobject near` and lists the results; clicking one selects it. After `.gobject add`, A parses `(GUID: n)` and selects the new object at once. The "Placed Object" pane then runs `.gobject move/turn/activate/delete <guid>`, `.go gameobject <guid>` and `.gobject info guid <guid>` on the selection. | `Page_Objects.lua` (Placed Object pane, `pdefs`); `Core.lua` `ns.Near`, `CaptureNear`, `CaptureObject`, `ns.SelectObject` | **Screen + Core.** Add a "Placed object" mode to `Screens/Builder.lua`, plus a `Spawns:Near(kind)` and `Spawns:Selected` parser in `Core/Spawns.lua`. This is easier in B because the addon channel ties each output line to its request. B's existing rows `bd.gomove`, `bd.goturn`, `bd.goactivate`, `bd.godel`, `bd.gogo` and `bd.goinfoguid` could take `{guid}` from the selection. |
| H2 | Creatures | **Clickable "Near Me" creature spawns.** A parses `.npc near` and lists the spawns; a click sends `.go creature <guid>` and previews that entry. | `Page_Creatures.lua` (near tab); `Core.lua` `CaptureNear` | **Screen + Core.** Add a "Near me" tab to `spawnpicker` that reuses the parser from H1. B's `bd.npcnear` only prints the output. |
| H3 | Events | **Events screen.** It has: a festival quick-pick (12 festivals; see the list below the table) that runs `.lookup event <query>`; clickable results with a running/not-running marker; "Show Active Events" (`.event activelist`, parsed); Start, Stop and Details (`.event start/stop/info <id>`), with Start and Stop confirmed; and session notes of each event's state after Start or Stop. | `Page_Events.lua` (whole file); `Page_Server.lua` (World Events list: left-click starts, right-click stops); `Locales/Events.lua` | **Screen.** Add an "Events" screen in World that replaces the `wd.ev*` cards and parses `gameevent` links. Mark `wd.evstart` and `wd.evstop` `danger` (A confirms both). |
| H4 | Spells | **Clickable spell search and a class spell library.** Global search (`.lookup spell`) gives a list; you pick one and confirm, and A sends `.learn <id>` to you or to your target. A checks again before sending that the target hasn't changed. The Class Library browses `CLASS_SPELLS` by class, with names and icons from the client. | `Page_Spells.lua` (search and class tabs, `learn.onClick` with `ns.Confirm` and the re-check) | **Screen.** Add a "Spells" screen under Players or World. B's spell picker (`UI/Picker.lua`) only fills a field, and `wd.spell` only prints output. |
| H5 | Spells | **"Learn All Class Spells"**: one confirmation, then every rank at every level of the recipient's own class, as a batch of `.learn <id>`. When you teach yourself, spells you already know are skipped. | `Page_Spells.lua` `learnAll` (about lines 180–270); `Core.lua` `ns.SendMany` | **Core + Row.** Add a `Transport:RunMany(cmds)`; the addon channel sends it with no click restriction. The action rows come from `O.Data.classSpells`. B's `pl.learnlevel` (`.learn all mylevel`) only covers up to the current level. |
| H6 | Professions | **Professions panel** for 12 professions, for you or your target (bots too). Learn = rank 1 `.learn <rank1>`. Set level = `.learn` each needed rank, then `.setskill <skill> <lvl>`. Max = every rank, then `.setskill <skill> 300 300`. Max + recipes adds `.learn all recipes <Name>`. Remove = `.unlearn <rank1> all`. Each action is confirmed, and A checks the target again before sending. Your own skill level is shown. | `Page_Spells.lua` `PROFESSIONS` table (skill ids and rank spell ids), `cmds` builder (about lines 380–410) | **Row + Core.** Add composite rows (a `cmds` list instead of a single `cmd`), or a small Professions screen. This needs `RunMany` (H5). Copy A's `PROFESSIONS` table into `Data/Skills.lua`. B has `pl.setskill`, `pl.learnrecipes` and `pl.learncrafts`, but no rank learning and no remove. |
| H7 | GM/self | **Toggle state the server actually reports.** A parses about 40 reply strings ("GM mode is on", "Godmode is off…", "<name>'s Fly Mode on", "Accepting Whisper: on", taxi messages). After login it sends `.gm visible` and `.gm chat` with no argument; these only report the state. The GM-state pill in the header shows GM mode, and clicking it toggles. | `Core.lua` `REPLIES`, `ParseToggle`, `FlushStateQuery`; `Main.lua` pill | **Core.** In `Core/State.lua`, also match reply lines (`REQUEST_OUTPUT`) to set the state, and probe at login over the addon channel, where no click is needed. B's state today is only "what Overseer last set", and it is unknown after a /reload. |
| H8 | Teleport | **Quick-teleport tiles and clickable place search.** The tiles cover Alliance and Horde capitals, neutral towns (Moonglade, GMIsland, BootyBay, Gadgetzan, Ratchet, Everlook) and the Forever zones (`Zephras`, `ScarletEnclave`, `HyjalCrater`, `DrownedCity`, `KroldokStronghold`, `CityOfDalaran`, `Naxx`). Orgrimmar uses `.go xyz 1676.21 -4315.29 61.53 1`, because the stock game_tele row drops you under the old city. `.lookup tele` results are a list: left-click asks first, then sends `.tele <name>`; right-click fills "teleport a player". | `Page_Teleport.lua` `GROUPS`, `teleList` | **Row + Screen.** Each tile can be a generated Catalog row in `travel` (as with `BROKERS`), so search finds it. The clickable lookup list belongs in a small Travel screen. |

**Event quick-pick list for H3** (search text in parentheses): Darkmoon Faire ("Darkmoon"), Stranglethorn
Fishing Extravaganza ("Fishing"), Lunar Festival ("Lunar"), Love is in the Air ("Love is"), Noblegarden,
Children's Week ("Children"), Midsummer Fire Festival ("Midsummer"), Fireworks Spectacular ("Fireworks"),
Harvest Festival ("Harvest"), Brewfest, Hallow's End ("Hallow"), Feast of Winter Veil ("Winter Veil").

### Medium value

| # | Area | Gap | A: commands, and where | Fit in B |
|---|---|---|---|---|
| M1 | Teleport | **Personal bookmarks with the exact position.** "Save Here" sends `.gps`, parses x, y, z, map and orientation, and keeps the spot in SavedVariables, private to the GM. A click runs `.go xyz x y z map o`. A bookmark saved without z works only on the same map. | `Page_Teleport.lua` bookmarks; `Core.lua` `ns.Gps`, `CaptureGps` | **Core + Row.** Add a `place` favorite kind that stores coordinates. B only has `.tele add`, which writes to the world DB and shows to every GM. Add an optional `{o}` field to `tr.xyz`. |
| M2 | Players | **Quick presets.** Level −1, +1, +5 and +10 (`.levelup [name] n`); a level stepper (`.character level`); gold +10g, +100g and +1000g (`.modify money 100000` and up). | `Page_Player.lua` LEVEL & GOLD | **Core (UI).** Add a "quick values" option on number fields in `UI/ActionList.lua`, e.g. `presets = {…}` on the field. Also make the name on `pl.levelup` and `pl.level` optional, so they work on the target. |
| M3 | Moderation | **Mute and ban duration pickers, and a required ban reason.** Mute: 15 m, 1 h, 1 d. Ban: 1h, 1d, 7d, 30d, permanent (`-1`). A refuses to ban with no reason. A also confirms `.mute`. | `Page_Player.lua` DISCIPLINE (`MUTES`, `BANS`, `BanCmd`) | **Row.** Make `md.mute.minutes` and `md.banchar/acc.duration` `choice` fields (or presets, as in M2). Set `optional=false` on REASON for bans. Consider `danger` on `md.mute`. |
| M4 | Creatures | **Spawn confirmation with a 3D preview.** `.npc add`, `.npc add temp`, `.gobject add` and `.gobject add temp … 30` open a confirmation that shows the creature's model. A separate "Confirm spawns" setting controls it. | `Core.lua` `ns.Run` (`opts.spawn`); `Widgets.lua` `ns.Confirm` (`opts.creature`) | **Core.** Add a `spawn = true` flag on `bd.npcadd`, `bd.npctemp`, `bd.goadd` and `bd.gotemp`; a `confirmSpawn` setting; and a model in a custom confirm frame. B's `UI:Confirm` is a text-only StaticPopup. |
| M5 | Console | **Saved commands** (up to 60, kept between sessions; click sends, right-click removes) and a persisted, clickable history (40). | `Page_Console.lua`; `Core.lua` `PushList("savedCmds")` | **Screen.** Add a "Saved" list to `Screens/Console.lua`. B's Up/Down history lives only in memory, though the log itself is saved. |
| M6 | Console / safety | **Commands typed in the console are checked for danger too.** `ns.IsDangerous` matches a prefix list, so a typed `.ban …`, `.server shutdown`, `.npc delete` and so on asks first. | `Core.lua` `DANGER_PREFIXES`, `ns.IsDangerous`, `ns.Run` | **Core.** Put the prefix check in `Transport:Run`, or in the console and `/ov run`. B's console sends with no confirmation. |
| M7 | Safety | **Wider danger list.** A also confirms `.npc move`, `.mute`, `.unban`, `.character rename/customize/changerace/changefaction`, `.tele add`, `.event start/stop` and `.playerbot summonall` (with a text warning). | `Core.lua` `DANGER_PREFIXES`; `Page_Bots.lua` | **Row.** Add `danger = true` to `bd.npcmove`, `md.mute`, `pl.rename`, `pl.customize`, `pl.faction`, `pl.race`, `wd.evstart`, `wd.evstop` and `bt.summonall`. That's a judgement call; A errs toward asking. |
| M8 | Items | **Item filters**: minimum quality (Poor through Legendary, saved), and item type: armor (class 4), weapons (class 2), mounts (class 15/5). | `Page_Items.lua` `qdd`, `categoryDD`, the `filter` function | **Screen.** Add two choices above the results in `Screens/Gift.lua`, filtering on `GetItemInfo`. |
| M9 | Creatures | **Targeted NPC panel.** It shows a 3D model of the target, and puts Info, Come, Move, Follow, Stop follow, Respawn, GUID, Kill, Delete, Set level (stepper), Say/Yell (one shared text box) and Morph (`.morph <display>`) on one card. | `Page_Creatures.lua` `tdefs` | **Screen (light).** B has all of these as `bd.npc*` and `me.*` rows. What's missing is putting them on one card with a model and the target's name, like the player bar (`subject = "creature"`). |
| M10 | Players | **3D model and identity of the target on the player card**: level, race, class and guild. | `Page_Player.lua` `PaintWho` | **Core (UI).** Add a model and a line of identity to the player bar in `UI/ActionList.lua`. |
| M11 | GM/self | **Speed and size sliders with presets.** Speed 1–10 with 1, 2, 3, 5, 10; scale 0.5–3 with 0.5, 1, 1.5, 2, 3. A sends on mouse-up and remembers the speed. | `Page_GM.lua` `Slider` | **Core (UI).** Use field presets (M2) on `me.speed` and `me.scale`. B's bar has only speed 1, 3 and 10. |

### Low value

| # | Area | Gap | A: commands, and where | Fit in B |
|---|---|---|---|---|
| L1 | Items | "Undress" toggle on the gift preview: shows the item on your bare character. | `Page_Items.lua` `undress` | **Screen.** Add a toggle in `Gift.lua` that calls `model:Undress()`. |
| L2 | Items | "Who Has It?" button on the selected item (`.list item <id>`). | `Page_Items.lua` `where` | **Screen.** Add a third button in Gift that runs `it.who` with the selected id. |
| L3 | Items | Shift-clicking an item while the search box has focus puts its id in the box and searches. | `Page_Items.lua` `OnLink` | **Screen.** B's `ChatEdit_InsertLink` hook puts the link in the field. Gift could also search on it at once. |
| L4 | GM/self | `.bank` and `.mailbox` are shown **disabled** with the note "no window on WoW Forever yet". | `Page_GM.lua` | **Row.** Mark `me.bank` and `me.mailbox` with a desc warning or a `disabled` flag. Check them on the current server first. |
| L5 | Server | Restart/shutdown delay as presets (1, 5, 15, 30 min), remembered between sessions. | `Page_Server.lua` `DELAYS` | **Row.** Add presets on `sv.restart` and `sv.shutdown` `seconds` (M2). |
| L6 | Bots | World population as a lit segmented control that remembers the last pressed value. | `Page_Bots.lua` | **Row.** B's `bt.setpop` choice is equivalent. Only the "remember last" part is missing. |
| L7 | Settings/UI | **Options:** window lock, "always on top" strata, echo of sent commands in chat, a "confirm spawns" toggle, a continuous scale slider (0.6–1.5), and a panel in Blizzard Options > AddOns. | `Settings.lua` | **Screen + Core.** Add rows in `Screens/Settings.lua`, and register a canvas with `Settings.RegisterCanvasLayoutCategory`. |
| L8 | Settings/UI | **Slash commands and window behavior:** `/fgm <section>` jumps to a page; `/fgm minimap`; `/fgm lang <code>`; `/fgm help`; the global `ForeverGMPanel_Toggle()` for macros; Esc closes the window (`UISpecialFrames`); the footer shows the last command; credits, Discord and donate buttons. | `Settings.lua` (slash), `Main.lua` | **Core.** Add `/ov <room>`, `help` and `minimap` to `Core/Init.lua`. Keep a global toggle and the `/fgm` alias when renaming. Check whether B's Window is in `UISpecialFrames`. Keep Tempritscher's credit and Discord link visible after the rename. |

### Localization (its own area; high effort, high reach)

| | A | B |
|---|---|---|
| Mechanism | `ns.T("English text")`, gettext-style: the English string is the key, with a fallback to English. `FGM_LOCALES[code]` tables. Language follows the client by default, can be changed in Settings or with `/fgm lang`, and every label redraws live (`ns.On("LANG")`). | **None.** Every string is a literal in Catalog rows, screens and widgets. The only locale logic is in `Core/Palette.lua`, which falls back to game fonts for koKR, zhCN, zhTW and ruRU titles. That's a needed first step, but not localization. |
| Locales | enUS and enGB (source), **deDE, esES, frFR, itIT, koKR, ptBR, ruRU, zhCN, zhTW** (full), and **esMX** (16 overrides on esES): 12 language options, 10 translation files. | enUS only. |
| Size | About **533 strings** per full locale in `Locales/<code>.lua`. Add about 40 per locale from `Locales/Spellbook.lua` (378 keys over 9 locales) and 27 from `Locales/Events.lua` (UI text plus festival names, matched by position). That's **about 600 strings per locale**, about 5,400 translated strings in total. The TOC `## Notes-xxXX` lines are localized too. | |
| Port | **Core**: add `O.L` (or `O:T(s)`) with A's English-key fallback, and wrap `label`, `desc`, field `label` and `placeholder` in Catalog Render and paint. This also needs a `LANG_CHANGED` repaint. A's translations can seed B's tables where the English text matches, but most of B's wording differs, so expect re-keying or new translations. Commands, and the event search text, must stay English. | |

---

## B has, A lacks (brief)

- **Addon-channel transport.** Each request has an id, so output lines, ok and failed are captured per
  request, and RBAC is checked server-side. B falls back to whispered chat. There are no combat or click limits,
  and every card shows its result.
- **Full ticket system.** Bug, complaint and suggestion tickets, with unread marks, sorting, assign, comment,
  close, the player's card, and live updates. A only has three `.ticket … list` buttons.
- **Action search** (Ctrl-F), a compact **GM bar** while playing, `Bindings.xml` key binding, and screenshot
  tooling (`/ov shots`).
- **Favorites across kinds** (player, item, creature, object, place), with a Desk overview.
- **Moderation:** ban account, unban account, ban history (`baninfo`), `banlist`; kick with a reason.
- **Players:** alt lookup by account, IP or email; deleted characters (list, restore, purge); `character erase`;
  `pdump write/load`; reset spells and stats; unlearn; spell, skill and profession pickers.
- **Items:** item sets (`additem set`, set by mail); enchanting an equipped item with an enchant picker
  (`item enchant`); mailing a letter or money; giving to a named player at a set count.
- **Builder:** creature follow, say and yell from any card; temp spawn with or without loot; object info by
  entry or guid; nearest object.
- **Travel:** teleport a group, go to coordinates, go to a creature by entry, `.tele add/del`.
- **World:** `notify`, `gmnotify`, quest lookup.
- **Server:** idle restart and idle shutdown, `server exit`, set MOTD, toggle the ticket system, reloads for
  everything, loot, quests and NPCs.
- **Bots:** your own party (`.bot add/list/call/dismiss`), hiring rules and mode, 40 hire-broker teleports, login
  and logout of one bot, delete a bot, wipe the fleet, `loginall` with a cap, list pages.
- **Engineering:** headless tests (`make test`), generated data (`tools/gendata.py`) with bigger class-spell,
  skill and enchant tables, and release-please.

## UX from A worth keeping

1. **Confirmations:** spawns get their own toggle and a 3D model in the dialog. The danger check is a prefix
   list, so it covers the console. Event start and stop always ask. A checks the target again just before a
   batch of learn commands goes out, and aborts if it changed.
2. **Quick picks:** festivals, capitals and Forever zones (with the Orgrimmar coordinate fix), level, gold,
   speed and size presets, mute and ban durations, and restart delays.
3. **Live previews:** the target's model on the player and NPC cards, creature models in the spawn
   confirmation, and the Undress toggle. B already has the item, creature and object previews.
4. **Server replies parsed into UI state:** toggle lights, near-me lists, the selected object after placing,
   the event running state, and GPS for bookmarks.
5. **Settings:** lock, always on top, echo, confirm spawns, scale slider, language, and a Blizzard Options panel
   entry.
6. **Localization:** 11 translations plus enGB, switchable live. B needs a mechanism before it can take any of
   them.
7. **Small touches:** tooltips show the exact command (B does too); the footer shows the last command; Esc
   closes the window; `/fgm <section>`.
