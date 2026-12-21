----------------------------------------------------------------------
-- ForeverGMPanel - favorites: players, items, creatures, objects and places you come back to.
--
-- Kept in ForeverGMPanelDB.favorites[kind] as a list in the order starred: { id = ..., name = ... }. A player's
-- and a place's id is its name; an item's, creature's and object's is its entry. A place saved with
-- `tele add <name>` is starred when the server says ok, and unstarred by `tele del <name>`, whichever screen
-- (or the Console) ran it. The old `favorites.tele` list, which nothing filled, is folded into `place`.
----------------------------------------------------------------------
local O = ForeverGMPanel
local Fav = O:Module("Favorites")

Fav.KINDS = { "player", "item", "creature", "object", "place" }
Fav.LABEL = { player = "Player", item = "Item", creature = "Creature", object = "Object", place = "Place" }
Fav.NUMERIC = { item = true, creature = true, object = true }

local function store(kind)
    local all = O.db and O.db.favorites
    if not all then return {} end
    all[kind] = all[kind] or {}
    return all[kind]
end

-- The id a record is kept under: a number for entries, a name (case kept, compared without case) otherwise.
function Fav.Id(kind, id)
    if Fav.NUMERIC[kind] then return tonumber(id) end
    id = tostring(id or ""):gsub("^%s+", ""):gsub("%s+$", "")
    return id ~= "" and id or nil
end

local function same(kind, a, b)
    if Fav.NUMERIC[kind] then return a == b end
    return tostring(a):lower() == tostring(b):lower()
end

function Fav:List(kind) return store(kind) end

function Fav:Find(kind, id)
    id = Fav.Id(kind, id)
    if id == nil then return nil end
    for i, rec in ipairs(store(kind)) do if same(kind, rec.id, id) then return rec, i end end
end

function Fav:Has(kind, id) return self:Find(kind, id) ~= nil end

-- Star a record ({ id, name }); returns it, or nil when the id is not usable.
function Fav:Add(kind, rec)
    local id = Fav.Id(kind, rec and rec.id)
    if id == nil or not Fav.LABEL[kind] then return nil end
    local have = self:Find(kind, id)
    if have then
        if rec.name and rec.name ~= "" then have.name = rec.name end
        return have
    end
    local name = rec.name
    if not name or name == "" then name = Fav.NUMERIC[kind] and (Fav.LABEL[kind] .. " " .. id) or tostring(id) end
    local new = { id = id, name = name }
    table.insert(store(kind), new)
    O:Fire("FAVORITES_CHANGED", kind)
    return new
end

function Fav:Remove(kind, id)
    local _, i = self:Find(kind, id)
    if not i then return false end
    table.remove(store(kind), i)
    O:Fire("FAVORITES_CHANGED", kind)
    return true
end

-- Star or unstar; returns whether it is starred now.
function Fav:Toggle(kind, rec)
    if self:Has(kind, rec and rec.id) then self:Remove(kind, rec.id); return false end
    return self:Add(kind, rec) ~= nil
end

-- Every favorite whose name or id contains all of `query`'s words: { { kind = , rec = }, ... }, kinds in order.
function Fav:Search(query)
    local words = {}
    for w in tostring(query or ""):lower():gmatch("%S+") do words[#words + 1] = w end
    local out = {}
    if #words == 0 then return out end
    for _, kind in ipairs(self.KINDS) do
        for _, rec in ipairs(store(kind)) do
            local hay = (tostring(rec.name) .. " " .. tostring(rec.id) .. " " .. kind):lower()
            local all = true
            for _, w in ipairs(words) do if not hay:find(w, 1, true) then all = false; break end end
            if all then out[#out + 1] = { kind = kind, rec = rec } end
        end
    end
    return out
end

-- Fold the old place list (names, or records) into `place`.
function Fav:Migrate()
    local all = O.db.favorites
    if type(all.tele) ~= "table" then return end
    for _, v in ipairs(all.tele) do
        local name = type(v) == "table" and (v.name or v.id) or v
        if name then self:Add("place", { id = name, name = name }) end
    end
    all.tele = nil
end

function Fav:Init()
    self:Migrate()
    O:Listen("REQUEST_DONE", function(req)
        if not (req.status == "ok" or req.status == "done") then return end
        local added = req.cmd:match("^tele add (.+)$")
        if added then Fav:Add("place", { id = added, name = added }) end
        local deleted = req.cmd:match("^tele del (.+)$")
        if deleted then Fav:Remove("place", deleted) end
    end)
end
