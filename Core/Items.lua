----------------------------------------------------------------------
-- ForeverGMPanel - item lookup and gifting.
--
-- Lookup runs `lookup item <text>` and reads the server's lines, which are
--     <id> - |cffffffff|Hitem:<id>::...|h[<name>]|h|r      (trinity_string 512, LANG_ITEM_LIST_CHAT)
-- plus a "only the first N" line when the server's MaxResultsLookupCommands cuts the list short. A typed
-- number or a shift-clicked item link skips the server and is the item itself.
--
-- A gift goes one of two ways:
--   bags   `additem to <name> <id> <count>`       the player must be online
--   mail   `send items <name> "<subject>" "<text>" <id>:<count>`   works offline; arrives in their mailbox
----------------------------------------------------------------------
local O = ForeverGMPanel
local Items = O:Module("Items")

Items.recent = {}   -- items gifted this session, newest first (also in ForeverGMPanelDB.recentItems)

-- One lookup line -> { id, name } or nil.
function Items.ParseLine(line)
    if type(line) ~= "string" then return nil end
    local id = line:match("|Hitem:(%d+)") or line:match("^%s*(%d+)%s*%-")
    if not id then return nil end
    local name = line:match("|h%[(.-)%]|h") or line:match("%[(.-)%]") or line:match("^%s*%d+%s*%-%s*(.-)%s*$")
    return { id = tonumber(id), name = name or ("Item " .. id) }
end

-- One `lookup item set` line -> { id, name, set = true } or nil (trinity_string 518, |Hitemset:<id>|h[name]|h).
function Items.ParseSetLine(line)
    if type(line) ~= "string" then return nil end
    local id = line:match("|Hitemset:(%d+)") or line:match("^%s*(%d+)%s*%-")
    if not id then return nil end
    local name = line:match("|h%[(.-)%s*%]|h") or line:match("%[(.-)%s*%]") or ("Set " .. id)
    return { id = tonumber(id), name = name, set = true }
end

-- What the player typed, if it already names one item: a number or an item link.
function Items.Direct(text)
    text = tostring(text or "")
    local id = text:match("|Hitem:(%d+)") or text:match("^%s*(%d+)%s*$")
    if not id then return nil end
    return { id = tonumber(id), name = text:match("|h%[(.-)%]|h") or ("Item " .. id) }
end

-- Look items up. cb(results, info): results = { {id, name}, ... }; info.capped when the server cut the
-- list, info.req the request (its lines and status).
function Items:Lookup(text, cb)
    local direct = Items.Direct(text)
    if direct then
        cb({ direct }, { direct = true })
        return
    end
    text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if #text < 2 then
        cb({}, { tooShort = true })
        return
    end
    O.Transport:Run("lookup item " .. text, function(req)
        local results, seen, capped = {}, {}, false
        for _, line in ipairs(req.lines) do
            local item = Items.ParseLine(line)
            if item and not seen[item.id] then
                seen[item.id] = true
                results[#results + 1] = item
            elseif not item and line:lower():find("%d") and line:lower():find("result") then
                capped = true
            end
        end
        cb(results, { capped = capped, req = req })
    end, { source = "items", label = "Find item: " .. text })
end

-- Look item sets up; cb(results, info) as Lookup.
function Items:LookupSets(text, cb)
    local id = tostring(text or ""):match("|Hitemset:(%d+)") or tostring(text or ""):match("^%s*(%d+)%s*$")
    if id then
        cb({ { id = tonumber(id), name = "Set " .. id, set = true } }, { direct = true })
        return
    end
    text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if #text < 2 then
        cb({}, { tooShort = true })
        return
    end
    O.Transport:Run("lookup item set " .. text, function(req)
        local results, seen = {}, {}
        for _, line in ipairs(req.lines) do
            local set = Items.ParseSetLine(line)
            if set and not seen[set.id] then
                seen[set.id] = true
                results[#results + 1] = set
            end
        end
        cb(results, { req = req })
    end, { source = "items", label = "Find item set: " .. text })
end

-- The pieces of item set `id` as item ids, when this client can say (C_LootJournal on clients that have it);
-- nil when it can't. Used for the set preview and for mailing a set.
function Items.SetPieces(id)
    if C_LootJournal and C_LootJournal.GetItemSetItems then
        local ok, list = pcall(C_LootJournal.GetItemSetItems, id)
        if ok and type(list) == "table" and #list > 0 then
            local out = {}
            for _, piece in ipairs(list) do
                local itemId = type(piece) == "table" and (piece.itemID or piece.itemId) or piece
                if tonumber(itemId) then out[#out + 1] = tonumber(itemId) end
            end
            if #out > 0 then return out end
        end
    end
    return nil
end

-- A whole set: `additem set <id>` gives every piece to your targeted player, or to you with no player
-- targeted (the command takes no name). By mail it needs the pieces (Items.SetPieces), at most 12 per mail.
function Items:SetGiftCommand(set, name, method, subject, body)
    if not set or not set.id then return nil, "Choose a set first." end
    if method == "mail" then
        local pieces = Items.SetPieces(set.id)
        if not pieces then return nil, "This client can't list the set's pieces, so it can't be mailed. Use Into bags." end
        name = tostring(name or ""):gsub("%s", "")
        if name == "" then return nil, "Who is it for? Type a name, or use Me or Target." end
        local parts = {}
        for i = 1, math.min(12, #pieces) do parts[i] = pieces[i] .. ":1" end
        subject = tostring(subject or ""):gsub('"', "'"); if subject == "" then subject = set.name or "A gift" end
        body = tostring(body or ""):gsub('"', "'"); if body == "" then body = "From the game masters." end
        return string.format('send items %s "%s" "%s" %s', name, subject, body, table.concat(parts, " "))
    end
    return "additem set " .. set.id
end

-- The command that delivers `count` of item `id` to `name` by `method` ("bags" or "mail").
-- Returns cmd, or nil and the reason.
function Items:GiftCommand(id, name, count, method, subject, body)
    id, count = tonumber(id), tonumber(count) or 1
    name = tostring(name or ""):gsub("%s", "")
    if not id then return nil, "Choose an item first." end
    if name == "" then return nil, "Who is it for? Type a name, or use Me or Target." end
    if count < 1 or count ~= math.floor(count) then return nil, "Count must be a whole number, 1 or more." end
    if method == "mail" then
        subject = tostring(subject or ""):gsub('"', "'")
        body = tostring(body or ""):gsub('"', "'")
        if subject == "" then subject = "A gift" end
        if body == "" then body = "From the game masters." end
        return string.format('send items %s "%s" "%s" %d:%d', name, subject, body, id, count)
    end
    return string.format("additem to %s %d %d", name, id, count)
end

function Items:Gift(item, name, count, method, subject, body, cb)
    local cmd, why = self:GiftCommand(item and item.id, name, count, method, subject, body)
    if not cmd then return nil, why end
    self:Remember(item)
    return O.Transport:Run(cmd, cb, { source = "gift",
        label = string.format("Gift %dx %s to %s", tonumber(count) or 1, item.name or item.id, name) })
end

function Items:Remember(item)
    if not item or not item.id then return end
    local list = O.db and O.db.recentItems or self.recent
    for i = #list, 1, -1 do if list[i].id == item.id then table.remove(list, i) end end
    table.insert(list, 1, { id = item.id, name = item.name })
    while #list > 20 do table.remove(list) end
    O:Fire("RECENT_ITEMS_CHANGED")
end

function Items:Recent()
    return O.db and O.db.recentItems or self.recent
end

-- The client's view of an item: icon, colored name, quality, max stack. Fields can be nil until the client
-- has the item cached; GET_ITEM_INFO_RECEIVED then fires and screens redraw.
-- Modern clients (the Forever client among them) have C_Item.GetItemInfo and no global GetItemInfo; older
-- ones the reverse. Calling the missing one was the "Find items shows nothing" bug.
local getItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
function Items.Info(id)
    local icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or (GetItemIcon and GetItemIcon(id))
    local name, link, quality, stack
    if getItemInfo then
        local _
        name, link, quality, _, _, _, _, stack = getItemInfo(id)
    end
    return { icon = icon or "Interface\\Icons\\INV_Misc_QuestionMark", name = name, link = link,
             quality = quality, stack = stack }
end

function Items:Init()
    if O.db then O.db.recentItems = O.db.recentItems or {} end
    O:On("GET_ITEM_INFO_RECEIVED", function() O:Fire("ITEM_INFO") end)
end
