----------------------------------------------------------------------
-- Overseer - the catalog: every action the interface offers, as data.
--
-- An action:
--   id       unique, "room.thing"
--   room     the room it lives in; entry: the entry (side list) inside that room
--   label    what the button says; desc: one line under it
--   cmd      the command, without the dot; {key} is replaced by the field of that key
--   fields   { key, label, type, optional, default, placeholder, options }
--            type: "player" (a character name; empty + optional = your target), "text", "number",
--                  "quoted" (wrapped in double quotes, for mail subjects), "choice" (options = { {value, label} })
--   danger   destructive: asks first (settings.confirmDanger), drawn in red
--   target   "player", "creature" or "object": works on what you have targeted; said on the card
--   tags     extra words the search matches
-- Commands and argument orders are checked against ForeverCore's src/server/scripts/Commands/cs_*.cpp.
----------------------------------------------------------------------
local O = Overseer
local Catalog = O:Module("Catalog")

local P_OPT  = { key = "name", label = "Player", type = "player", optional = true, placeholder = "Name, or empty for your target" }
local P_REQ  = { key = "name", label = "Player", type = "player", placeholder = "Character name" }
local REASON = { key = "reason", label = "Reason", type = "text", placeholder = "Shown to the player and in the log" }

local function onoff(key)
    return { key = key, label = "State", type = "choice", default = "on",
             options = { { value = "on", label = "On" }, { value = "off", label = "Off" } } }
end

Catalog.actions = {
    ------------------------------------------------------------------ Desk: my GM state
    { id = "me.gm",       room = "desk", entry = "me", label = "GM mode",            cmd = "gm {state}", fields = { onoff("state") },
      desc = "The GM tag, and players can't attack you.", tags = "tag" },
    { id = "me.visible",  room = "desk", entry = "me", label = "Visible to players", cmd = "gm visible {state}", fields = { onoff("state") },
      tags = "invisible invis hide" },
    { id = "me.fly",      room = "desk", entry = "me", label = "Fly",                cmd = "gm fly {state}", fields = { onoff("state") } },
    { id = "me.chat",     room = "desk", entry = "me", label = "GM chat badge",      cmd = "gm chat {state}", fields = { onoff("state") } },
    { id = "me.whispers", room = "desk", entry = "me", label = "Accept whispers",    cmd = "whispers {state}", fields = { onoff("state") } },
    { id = "me.god",      room = "desk", entry = "me", label = "God mode",           cmd = "cheat god {state}", fields = { onoff("state") },
      desc = "Take no damage.", tags = "invulnerable cheat" },
    { id = "me.cooldown", room = "desk", entry = "me", label = "No cooldowns",       cmd = "cheat cooldown {state}", fields = { onoff("state") }, tags = "cheat" },
    { id = "me.speed",    room = "desk", entry = "me", label = "Speed",              cmd = "modify speed all {speed}",
      fields = { { key = "speed", label = "Speed (1 = normal, up to 50)", type = "number", default = "1" } }, target = "player",
      desc = "Sets your target's speed, or yours with nothing targeted.", tags = "run fast" },
    { id = "me.gps",      room = "desk", entry = "me", label = "Where am I?",        cmd = "gps", desc = "Map, zone, coordinates and phase.", tags = "location coordinates" },
    { id = "me.gmlist",   room = "desk", entry = "server", label = "GMs online",     cmd = "gm ingame" },
    { id = "srv.info",    room = "desk", entry = "server", label = "Server info",    cmd = "server info", desc = "Uptime, players online, version.", tags = "uptime players" },
    { id = "srv.motd",    room = "desk", entry = "server", label = "Message of the day", cmd = "server motd" },

    ------------------------------------------------------------------ Players: the player card
    { id = "pl.pinfo",    room = "players", entry = "card", label = "Player info",   cmd = "pinfo {name}", fields = { P_OPT },
      desc = "Account, level, location, money, played time, IP, bans.", tags = "spy why info lookup" },
    { id = "pl.appear",   room = "players", entry = "card", label = "Go to player",  cmd = "appear {name}", fields = { P_REQ }, tags = "teleport tele" },
    { id = "pl.summon",   room = "players", entry = "card", label = "Summon to me",  cmd = "summon {name}", fields = { P_REQ }, tags = "teleport bring" },
    { id = "pl.revive",   room = "players", entry = "card", label = "Revive",        cmd = "revive {name}", fields = { P_OPT }, tags = "resurrect res" },
    { id = "pl.freeze",   room = "players", entry = "card", label = "Freeze",        cmd = "freeze {name}", fields = { P_OPT }, tags = "root stop" },
    { id = "pl.unfreeze", room = "players", entry = "card", label = "Unfreeze",      cmd = "unfreeze {name}", fields = { P_OPT } },
    { id = "pl.recall",   room = "players", entry = "card", label = "Send back",     cmd = "recall {name}", fields = { P_OPT },
      desc = "Back to where they were before your last teleport of them." },
    { id = "pl.unstuck",  room = "players", entry = "card", label = "Unstuck",       cmd = "unstuck {name} {where}",
      fields = { P_REQ, { key = "where", label = "To", type = "choice", default = "graveyard",
                          options = { { value = "graveyard", label = "Graveyard" }, { value = "inn", label = "Inn (hearth)" } } } } },
    { id = "pl.level",    room = "players", entry = "character", label = "Set level", cmd = "character level {name} {level}",
      fields = { P_REQ, { key = "level", label = "Level", type = "number" } } },
    { id = "pl.levelup",  room = "players", entry = "character", label = "Level up", cmd = "levelup {name} {levels}",
      fields = { P_REQ, { key = "levels", label = "Levels", type = "number", default = "1" } } },
    { id = "pl.money",    room = "players", entry = "character", label = "Give money", cmd = "modify money {copper}", target = "player",
      fields = { { key = "copper", label = "Copper (10000 = 1 gold; negative takes)", type = "number" } }, tags = "gold" },
    { id = "pl.rename",   room = "players", entry = "character", label = "Force rename at next login", cmd = "character rename {name}", fields = { P_REQ } },
    { id = "pl.customize", room = "players", entry = "character", label = "Allow customize at next login", cmd = "character customize {name}", fields = { P_REQ }, tags = "appearance" },
    { id = "pl.faction",  room = "players", entry = "character", label = "Allow faction change", cmd = "character changefaction {name}", fields = { P_REQ } },
    { id = "pl.race",     room = "players", entry = "character", label = "Allow race change", cmd = "character changerace {name}", fields = { P_REQ } },
    { id = "pl.rtalents", room = "players", entry = "character", label = "Reset talents", cmd = "reset talents {name}", fields = { P_OPT }, danger = true },
    { id = "pl.rspells",  room = "players", entry = "character", label = "Reset spells", cmd = "reset spells {name}", fields = { P_OPT }, danger = true },
    { id = "pl.rstats",   room = "players", entry = "character", label = "Reset stats", cmd = "reset stats {name}", fields = { P_OPT }, danger = true },
    { id = "pl.learn",    room = "players", entry = "character", label = "Teach spell", cmd = "learn {spell}", target = "player",
      fields = { { key = "spell", label = "Spell id or link", type = "text" } } },
    { id = "pl.unlearn",  room = "players", entry = "character", label = "Unlearn spell", cmd = "unlearn {spell}", target = "player",
      fields = { { key = "spell", label = "Spell id or link", type = "text" } } },
    { id = "pl.lookupacc", room = "players", entry = "find", label = "Characters on an account", cmd = "lookup player account {account}",
      fields = { { key = "account", label = "Account name", type = "text" } }, tags = "alts" },
    { id = "pl.lookupip", room = "players", entry = "find", label = "Characters from an IP", cmd = "lookup player ip {ip}",
      fields = { { key = "ip", label = "IP address", type = "text" } }, tags = "alts" },
    { id = "pl.lookupmail", room = "players", entry = "find", label = "Characters by email", cmd = "lookup player email {email}",
      fields = { { key = "email", label = "Email", type = "text" } } },

    ------------------------------------------------------------------ Travel
    { id = "tr.tele",     room = "travel", entry = "go", label = "Teleport to a place", cmd = "tele {loc}",
      fields = { { key = "loc", label = "Place", type = "text", placeholder = "Stormwind, Orgrimmar, GMIsland..." } }, tags = "port go" },
    { id = "tr.teleother", room = "travel", entry = "go", label = "Teleport a player to a place", cmd = "tele name {name} {loc}",
      fields = { P_REQ, { key = "loc", label = "Place", type = "text" } } },
    { id = "tr.telegroup", room = "travel", entry = "go", label = "Teleport my target's group", cmd = "tele group {loc}", target = "player",
      fields = { { key = "loc", label = "Place", type = "text" } } },
    { id = "tr.xyz",      room = "travel", entry = "go", label = "Go to coordinates", cmd = "go xyz {x} {y} {z} {map}",
      fields = { { key = "x", label = "X", type = "number" }, { key = "y", label = "Y", type = "number" },
                 { key = "z", label = "Z", type = "number", optional = true }, { key = "map", label = "Map id", type = "number", optional = true } } },
    { id = "tr.gocreature", room = "travel", entry = "go", label = "Go to a creature", cmd = "go creature id {entry}",
      fields = { { key = "entry", label = "Creature entry", type = "number" } } },
    { id = "tr.lookup",   room = "travel", entry = "places", label = "Find a place", cmd = "lookup tele {text}",
      fields = { { key = "text", label = "Part of the name", type = "text" } }, tags = "search" },
    { id = "tr.add",      room = "travel", entry = "places", label = "Save where I stand", cmd = "tele add {loc}",
      fields = { { key = "loc", label = "Name for it", type = "text" } } },
    { id = "tr.del",      room = "travel", entry = "places", label = "Delete a saved place", cmd = "tele del {loc}", danger = true,
      fields = { { key = "loc", label = "Place", type = "text" } } },

    ------------------------------------------------------------------ Items and rewards
    { id = "it.add",      room = "items", entry = "more", label = "Add item", cmd = "additem {item} {count}", target = "player",
      desc = "To your target, or to you.", tags = "give",
      fields = { { key = "item", label = "Item id or link", type = "text" }, { key = "count", label = "Count", type = "number", default = "1" } } },
    { id = "it.addto",    room = "items", entry = "more", label = "Add item to a player", cmd = "additem to {name} {item} {count}",
      fields = { P_REQ, { key = "item", label = "Item id or link", type = "text" }, { key = "count", label = "Count", type = "number", default = "1" } } },
    { id = "it.mailitems", room = "items", entry = "mail", label = "Mail items", cmd = "send items {name} {subject} {body} {items}",
      fields = { P_REQ, { key = "subject", label = "Subject", type = "quoted" }, { key = "body", label = "Text", type = "quoted" },
                 { key = "items", label = "Items (id:count id:count ...)", type = "text" } } },
    { id = "it.mailmoney", room = "items", entry = "mail", label = "Mail money", cmd = "send money {name} {subject} {body} {copper}",
      fields = { P_REQ, { key = "subject", label = "Subject", type = "quoted" }, { key = "body", label = "Text", type = "quoted" },
                 { key = "copper", label = "Copper", type = "number" } } },
    { id = "it.mail",     room = "items", entry = "mail", label = "Mail a letter", cmd = "send mail {name} {subject} {body}",
      fields = { P_REQ, { key = "subject", label = "Subject", type = "quoted" }, { key = "body", label = "Text", type = "quoted" } } },
    { id = "it.lookup",   room = "items", entry = "find", label = "Find an item", cmd = "lookup item {text}",
      fields = { { key = "text", label = "Part of the name", type = "text" } }, tags = "search" },
    { id = "it.who",      room = "items", entry = "find", label = "Who has this item", cmd = "list item {item}",
      fields = { { key = "item", label = "Item link (shift-click the item into the box)", type = "text" } } },

    ------------------------------------------------------------------ Builder (first pass: by target)
    { id = "bd.npcadd",   room = "builder", entry = "npc", label = "Spawn creature", cmd = "npc add {entry}",
      fields = { { key = "entry", label = "Creature entry", type = "number" } }, desc = "Where you stand, saved to the world." },
    { id = "bd.npcinfo",  room = "builder", entry = "npc", label = "Creature info", cmd = "npc info", target = "creature" },
    { id = "bd.npcmove",  room = "builder", entry = "npc", label = "Move creature here", cmd = "npc move", target = "creature" },
    { id = "bd.npclevel", room = "builder", entry = "npc", label = "Set creature level", cmd = "npc set level {level}", target = "creature",
      fields = { { key = "level", label = "Level", type = "number" } } },
    { id = "bd.npcdel",   room = "builder", entry = "npc", label = "Delete creature", cmd = "npc delete", target = "creature", danger = true },
    { id = "bd.npcnear",  room = "builder", entry = "npc", label = "Creatures near me", cmd = "npc near {dist}",
      fields = { { key = "dist", label = "Distance", type = "number", default = "10" } } },
    { id = "bd.npcfind",  room = "builder", entry = "npc", label = "Find a creature", cmd = "lookup creature {text}",
      fields = { { key = "text", label = "Part of the name", type = "text" } }, tags = "search" },
    { id = "bd.goadd",    room = "builder", entry = "object", label = "Spawn object", cmd = "gobject add {entry}",
      fields = { { key = "entry", label = "Object entry", type = "number" } } },
    { id = "bd.gonear",   room = "builder", entry = "object", label = "Objects near me", cmd = "gobject near {dist}",
      fields = { { key = "dist", label = "Distance", type = "number", default = "10" } } },
    { id = "bd.gotarget", room = "builder", entry = "object", label = "Nearest object", cmd = "gobject target",
      desc = "Shows the nearest object and its spawn id." },
    { id = "bd.godel",    room = "builder", entry = "object", label = "Delete object", cmd = "gobject delete {guid}", danger = true,
      fields = { { key = "guid", label = "Spawn id", type = "number" } } },
    { id = "bd.gofind",   room = "builder", entry = "object", label = "Find an object", cmd = "lookup object {text}",
      fields = { { key = "text", label = "Part of the name", type = "text" } }, tags = "search gameobject" },

    ------------------------------------------------------------------ Moderation
    { id = "md.kick",     room = "moderation", entry = "discipline", label = "Kick", cmd = "kick {name} {reason}", danger = true,
      fields = { P_REQ, { key = "reason", label = "Reason", type = "text", optional = true } } },
    { id = "md.mute",     room = "moderation", entry = "discipline", label = "Mute", cmd = "mute {name} {minutes} {reason}",
      fields = { P_REQ, { key = "minutes", label = "Minutes", type = "number", default = "15" }, REASON } },
    { id = "md.unmute",   room = "moderation", entry = "discipline", label = "Unmute", cmd = "unmute {name}", fields = { P_REQ } },
    { id = "md.banchar",  room = "moderation", entry = "bans", label = "Ban character", cmd = "ban character {name} {duration} {reason}", danger = true,
      fields = { P_REQ, { key = "duration", label = "Duration (1d, 12h, 30m; -1 = forever)", type = "text", default = "1d" }, REASON } },
    { id = "md.banacc",   room = "moderation", entry = "bans", label = "Ban account", cmd = "ban account {account} {duration} {reason}", danger = true,
      fields = { { key = "account", label = "Account", type = "text" }, { key = "duration", label = "Duration", type = "text", default = "1d" }, REASON } },
    { id = "md.unbanchar", room = "moderation", entry = "bans", label = "Unban character", cmd = "unban character {name}", fields = { P_REQ } },
    { id = "md.unbanacc", room = "moderation", entry = "bans", label = "Unban account", cmd = "unban account {account}",
      fields = { { key = "account", label = "Account", type = "text" } } },
    { id = "md.baninfo",  room = "moderation", entry = "bans", label = "Ban history", cmd = "baninfo character {name}", fields = { P_REQ } },
    { id = "md.banlist",  room = "moderation", entry = "bans", label = "Banned characters", cmd = "banlist character {filter}",
      fields = { { key = "filter", label = "Name contains", type = "text", default = "%" } } },

    ------------------------------------------------------------------ World
    { id = "wd.announce", room = "world", entry = "messages", label = "Announce to everyone", cmd = "announce {text}",
      fields = { { key = "text", label = "Message", type = "text" } }, tags = "broadcast" },
    { id = "wd.notify",   room = "world", entry = "messages", label = "Notify on screen", cmd = "notify {text}",
      fields = { { key = "text", label = "Message", type = "text" } }, desc = "Shown in the middle of every player's screen." },
    { id = "wd.gmannounce", room = "world", entry = "messages", label = "Announce to GMs", cmd = "gmannounce {text}",
      fields = { { key = "text", label = "Message", type = "text" } } },
    { id = "wd.events",   room = "world", entry = "events", label = "Active events", cmd = "event activelist" },
    { id = "wd.evstart",  room = "world", entry = "events", label = "Start event", cmd = "event start {id}",
      fields = { { key = "id", label = "Event id", type = "number" } } },
    { id = "wd.evstop",   room = "world", entry = "events", label = "Stop event", cmd = "event stop {id}",
      fields = { { key = "id", label = "Event id", type = "number" } } },
    { id = "wd.evfind",   room = "world", entry = "events", label = "Find an event", cmd = "lookup event {text}",
      fields = { { key = "text", label = "Part of the name", type = "text" } } },

    ------------------------------------------------------------------ Server
    { id = "sv.setmotd",  room = "server", entry = "control", label = "Set message of the day", cmd = "server set motd {text}",
      fields = { { key = "text", label = "Message", type = "text" } } },
    { id = "sv.tickets",  room = "server", entry = "control", label = "Turn the ticket system on or off", cmd = "ticket togglesystem",
      desc = "Switches whether players can open tickets. Run it again to switch back.", tags = "tickets support" },
    { id = "sv.saveall",  room = "server", entry = "control", label = "Save all players", cmd = "saveall" },
    { id = "sv.restart",  room = "server", entry = "control", label = "Restart server", cmd = "server restart {seconds} {reason}", danger = true,
      fields = { { key = "seconds", label = "In seconds", type = "number", default = "300" }, { key = "reason", label = "Reason", type = "text", optional = true } } },
    { id = "sv.shutdown", room = "server", entry = "control", label = "Shut down server", cmd = "server shutdown {seconds} {reason}", danger = true,
      fields = { { key = "seconds", label = "In seconds", type = "number", default = "300" }, { key = "reason", label = "Reason", type = "text", optional = true } } },
    { id = "sv.cancel",   room = "server", entry = "control", label = "Cancel restart / shutdown", cmd = "server shutdown cancel" },
    { id = "sv.reloadall", room = "server", entry = "reload", label = "Reload everything", cmd = "reload all", danger = true,
      desc = "Reloads every table the server can reload live. Can stall the server for a moment." },
    { id = "sv.reloadtele", room = "server", entry = "reload", label = "Reload teleport locations", cmd = "reload game_tele" },
    { id = "sv.reloadloot", room = "server", entry = "reload", label = "Reload loot", cmd = "reload all loot" },
    { id = "sv.reloadquest", room = "server", entry = "reload", label = "Reload quests", cmd = "reload all quest" },
    { id = "sv.reloadnpc", room = "server", entry = "reload", label = "Reload NPC data", cmd = "reload all npc" },
}

Catalog.byId = {}
for _, a in ipairs(Catalog.actions) do Catalog.byId[a.id] = a end

-- The actions of one room entry, in catalog order.
function Catalog:For(room, entry)
    local out = {}
    for _, a in ipairs(self.actions) do
        if a.room == room and (entry == nil or a.entry == entry) then out[#out + 1] = a end
    end
    return out
end

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

-- The command an action runs with `values` (key -> string). Returns cmd, or nil and the reason.
function Catalog:Render(action, values)
    values = values or {}
    local out = action.cmd
    for _, f in ipairs(action.fields or {}) do
        local v = trim(values[f.key])
        if v == "" and f.default ~= nil and not f.optional then v = tostring(f.default) end
        if v == "" then
            if not f.optional then return nil, (f.label or f.key) .. " is needed." end
        elseif f.type == "number" then
            if not tonumber(v) then return nil, (f.label or f.key) .. " must be a number." end
        elseif f.type == "quoted" then
            v = '"' .. v:gsub('"', "'") .. '"'
        elseif f.type == "player" then
            if v:find("%s") then return nil, (f.label or f.key) .. ": a character name has no spaces." end
        end
        out = out:gsub("{" .. f.key .. "}", (v:gsub("%%", "%%%%")))
    end
    out = out:gsub("{[%w_]+}", "")
    out = trim(out:gsub("%s%s+", " "))
    return out
end

-- Every action whose label, command, description or tags contain all of `query`'s words.
function Catalog:Search(query)
    local words = {}
    for w in tostring(query or ""):lower():gmatch("%S+") do words[#words + 1] = w end
    if #words == 0 then return {} end
    local out = {}
    for _, a in ipairs(self.actions) do
        local hay = (a.label .. " " .. a.cmd .. " " .. (a.desc or "") .. " " .. (a.tags or "") .. " " .. a.room):lower()
        local all = true
        for _, w in ipairs(words) do
            if not hay:find(w, 1, true) then all = false; break end
        end
        if all then out[#out + 1] = a end
    end
    return out
end
