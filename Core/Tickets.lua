----------------------------------------------------------------------
-- ForeverGMPanel - tickets: bug, complaint and suggestion tickets (TrinityCore's SupportMgr, cs_ticket.cpp).
--
-- The server's lines (trinity_string 2017-2025, read from ForeverCore's world database), colors removed:
--   list   Ticket: 5. Created by: Thrall Created: 3m 12s ago Assigned to: Jaina
--   view   ... Ticket Message: [the player's text, may span lines] GM Comment: [a comment]
-- After assign, unassign, comment, close or delete the server tells every online GM, as a system message
-- (SendGlobalGMSysMessage), not on the addon channel:
--          Ticket: 5. Created by: Thrall Closed by: Jaina
-- That line has no age ("... ago"), which is how it is told from a list line, and no ticket type, so any of
-- them refreshes all three lists. The request itself then gets only an error, if there was one.
-- New tickets are not announced: the lists are polled while connected through the addon channel (polling
-- over chat would print every list into the chat frame).
----------------------------------------------------------------------
local O = ForeverGMPanel
local Tickets = O:Module("Tickets")

Tickets.TYPES = { "bug", "complaint", "suggestion" }
Tickets.LABEL = { bug = "Bug", complaint = "Complaint", suggestion = "Suggestion" }
Tickets.POLL = 60          -- seconds between list refreshes
Tickets.list = {}          -- key -> ticket
Tickets.loaded = false     -- a refresh has finished at least once
Tickets.denied = {}        -- type -> true when the server refused to list it (no permission)

-- Remove WoW color codes and links from a server line.
function Tickets.Plain(s)
    s = tostring(s or "")
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")
    return s
end

-- "1d 2h 3m 4s" (or "3m4s") -> seconds, for sorting.
function Tickets.AgeSeconds(age)
    local total = 0
    local mult = { d = 86400, h = 3600, m = 60, s = 1 }
    for n, u in tostring(age or ""):gmatch("(%d+)%s*([dhms])") do total = total + tonumber(n) * mult[u] end
    return total
end

-- One list line -> { id, player, age, ageSeconds, assigned } or nil.
function Tickets.ParseListLine(line)
    local s = Tickets.Plain(line)
    local id = s:match("Ticket:%s*(%d+)%.")
    if not id then return nil end
    local age = s:match("Created:%s*(.-)%s+ago")
    if not age then return nil end   -- a broadcast, not a list line
    return {
        id = tonumber(id),
        player = s:match("Created by:%s*([^%s]+)"),
        age = age,
        ageSeconds = Tickets.AgeSeconds(age),
        assigned = s:match("Assigned to:%s*([^%s]+)"),
    }
end

-- A ticket change every GM is told about -> { id, what, by } or nil.
--   what: "closed", "assigned", "unassigned", "deleted", "comment"
function Tickets.ParseBroadcast(line)
    local s = Tickets.Plain(line)
    local id = s:match("Ticket:%s*(%d+)%.")
    if not id or s:find("Created:.-ago") then return nil end
    local function by(label) return s:match(label .. ":%s*([^%s]+)") end
    if s:find("Closed by:") then return { id = tonumber(id), what = "closed", by = by("Closed by") } end
    if s:find("Deleted by:") then return { id = tonumber(id), what = "deleted", by = by("Deleted by") } end
    if s:find("Unassigned by:") then return { id = tonumber(id), what = "unassigned", by = by("Unassigned by") } end
    if s:find("Added comment:") then return { id = tonumber(id), what = "comment" } end
    if s:find("Assigned to:") then return { id = tonumber(id), what = "assigned", by = by("Assigned to") } end
    return nil
end

-- A view's lines -> message, comment. The message can hold newlines; the server split it into lines.
function Tickets.ParseView(lines)
    local s = Tickets.Plain(table.concat(lines or {}, "\n"))
    local msg = s:match("Ticket Message:%s*%[(.-)%]%s*GM Comment:") or s:match("Ticket Message:%s*%[(.*)%]")
    local comment = s:match("GM Comment:%s*%[(.*)%]")
    return msg, comment
end

function Tickets.Key(kind, id) return kind .. ":" .. id end

----------------------------------------------------------------------
-- Reading the lists
----------------------------------------------------------------------
-- Refresh all three lists; cb() when all three have answered.
function Tickets:Refresh(cb)
    if self.refreshing then
        if cb then self.pendingCb = cb end
        return
    end
    self.refreshing = true
    local fresh, left = {}, #self.TYPES
    for _, kind in ipairs(self.TYPES) do
        O.Transport:Run("ticket " .. kind .. " list", function(req)
            if req.status == "fail" or req.status == "timeout" then
                Tickets.denied[kind] = req.status == "fail" or nil
            else
                Tickets.denied[kind] = nil
                for _, line in ipairs(req.lines) do
                    local t = Tickets.ParseListLine(line)
                    if t then
                        t.kind = kind
                        t.key = Tickets.Key(kind, t.id)
                        fresh[t.key] = t
                    end
                end
            end
            left = left - 1
            if left == 0 then Tickets:Merge(fresh); Tickets.refreshing = false
                local done = cb or Tickets.pendingCb
                Tickets.pendingCb = nil
                if done then done() end
            end
        end, { source = "tickets", quiet = true, label = "Ticket list: " .. kind })
    end
end

-- Keep what we learned from views (message, comment) across refreshes.
function Tickets:Merge(fresh)
    for key, t in pairs(fresh) do
        local old = self.list[key]
        if old and old.player == t.player then
            t.message, t.comment, t.viewed = old.message, old.comment, old.viewed
        end
    end
    self.list = fresh
    self.loaded = true
    self:PruneRead()
    O:Fire("TICKETS_CHANGED")
end

-- Fetch one ticket's message and comment; cb(ticket).
function Tickets:View(t, cb)
    O.Transport:Run(string.format("ticket %s view %d", t.kind, t.id), function(req)
        local msg, comment = Tickets.ParseView(req.lines)
        if msg then
            t.message, t.comment, t.viewed = msg, comment, true
        else
            t.viewError = req.lines[1] and Tickets.Plain(req.lines[1]) or "The server sent no message."
        end
        O:Fire("TICKETS_CHANGED", t)
        if cb then cb(t) end
    end, { source = "tickets", quiet = true, label = string.format("View %s ticket %d", t.kind, t.id) })
end

-- Tickets in order. opts: kind ("all" or a type), sort ("id", "player", "age", "assigned"), desc,
-- hideOthers (drop tickets assigned to another GM).
function Tickets:Sorted(opts)
    opts = opts or {}
    local me = UnitName("player")
    local out = {}
    for _, t in pairs(self.list) do
        if (opts.kind == nil or opts.kind == "all" or opts.kind == t.kind)
           and not (opts.hideOthers and t.assigned and t.assigned ~= me) then
            out[#out + 1] = t
        end
    end
    local by = opts.sort or "age"
    table.sort(out, function(a, b)
        local x, y
        if by == "player" then x, y = (a.player or ""):lower(), (b.player or ""):lower()
        elseif by == "assigned" then x, y = (a.assigned or "~"):lower(), (b.assigned or "~"):lower()
        elseif by == "id" then x, y = a.id, b.id
        else x, y = -a.ageSeconds, -b.ageSeconds end   -- oldest first
        if x == y then x, y = a.key, b.key end
        if opts.desc then return x > y end
        return x < y
    end)
    return out
end

function Tickets:Count()
    local n, unread, mine = 0, 0, 0
    local me = UnitName("player")
    for _, t in pairs(self.list) do
        n = n + 1
        if not self:IsRead(t) then unread = unread + 1 end
        if t.assigned == me then mine = mine + 1 end
    end
    return n, unread, mine
end

----------------------------------------------------------------------
-- Read marking: a ticket is read once opened. Keyed by type, id and creator, because `.ticket reset`
-- starts the ids again from 1.
----------------------------------------------------------------------
local function readKey(t) return t.kind .. ":" .. t.id .. ":" .. tostring(t.player) end

function Tickets:IsRead(t) return O.db and O.db.ticketsRead[readKey(t)] == true end

function Tickets:MarkRead(t, read)
    if not O.db then return end
    O.db.ticketsRead[readKey(t)] = read ~= false or nil
    O:Fire("TICKETS_CHANGED", t)
end

-- Forget read marks for tickets that are gone.
function Tickets:PruneRead()
    if not O.db then return end
    local live = {}
    for _, t in pairs(self.list) do live[readKey(t)] = true end
    for k in pairs(O.db.ticketsRead) do
        if not live[k] then O.db.ticketsRead[k] = nil end
    end
end

----------------------------------------------------------------------
-- Acting on a ticket. The server's answer to these goes to every GM as a broadcast, so the request's own
-- lines are only an error (ticket gone, assigned to someone else, ...). cb(ok, errorText).
----------------------------------------------------------------------
function Tickets.Command(t, action, arg)
    local base = string.format("ticket %s %s %d", t.kind, action, t.id)
    if action == "assign" or action == "comment" then
        arg = tostring(arg or ""):gsub("[\r\n]+", " "):gsub("^%s+", ""):gsub("%s+$", "")
        if arg == "" then return nil, action == "assign" and "Assign to whom?" or "Write a comment first." end
        if action == "assign" and arg:find("%s") then return nil, "A GM's name has no spaces." end
        return base .. " " .. arg
    end
    return base
end

function Tickets:Act(t, action, arg, cb)
    local cmd, why = Tickets.Command(t, action, arg)
    if not cmd then if cb then cb(false, why) end return end
    O.Transport:Run(cmd, function(req)
        local err = req.lines[1] and Tickets.Plain(req.lines[1])
        local ok = (req.status == "ok" or req.status == "done") and not err
        if req.status == "fail" then err = err or "The server refused." end
        if req.status == "timeout" then err = "No answer from the server." end
        if req.via == "chat" then ok, err = true, nil end   -- over chat the broadcast and errors look alike
        if cb then cb(ok, err) end
        Tickets:Refresh()
    end, { source = "tickets", label = string.format("%s %s ticket %d", action, t.kind, t.id) })
end

----------------------------------------------------------------------
function Tickets:Init()
    O.db.ticketsRead = O.db.ticketsRead or {}
    -- Another GM (or we) changed a ticket: refresh, once, shortly after.
    O:On("CHAT_MSG_SYSTEM", function(_, text)
        if not Tickets.ParseBroadcast(text) then return end
        if Tickets.soon then return end
        Tickets.soon = true
        O.Transport:After(0.5, function() Tickets.soon = false; Tickets:Refresh() end)
    end)
    -- Poll while connected through the addon channel.
    local function poll()
        if O.Transport.mode == "addon" then Tickets:Refresh() end
        O.Transport:After(Tickets.POLL, poll)
    end
    O:Listen("TRANSPORT_CHANGED", function(mode)
        if mode == "addon" and not Tickets.polling then
            Tickets.polling = true
            O.Transport:After(1, poll)
        end
    end)
end
