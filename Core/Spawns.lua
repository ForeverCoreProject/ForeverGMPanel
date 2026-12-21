----------------------------------------------------------------------
-- ForeverGMPanel - finding creatures and objects to spawn, and what they look like.
--
-- Lookup runs `lookup creature <text>` / `lookup object <text>` and reads the server's lines
-- (trinity_string 514 and 516, LANG_CREATURE_ENTRY_LIST_CHAT / LANG_GO_ENTRY_LIST_CHAT):
--     <entry> - |cffffffff|Hcreature_entry:<entry>|h[<name>]|h|r
--     <entry> - |cffffffff|Hgameobject_entry:<entry>|h[<name>]|h|r
-- A typed number is the entry itself, no round trip.
--
-- The preview: a creature is drawn by its entry (PlayerModel:SetCreature; the client asks the server for
-- the creature's display). An object has no such call, so ForeverGMPanel asks the server once per entry, quietly,
-- `gobject info <entry>`, whose "DisplayID: <n>" (trinity_string 5026) is looked up in O.Data.objectModels
-- (generated from the client's GameObjectDisplayInfo) for the model's FileDataID, drawn with SetModel.
----------------------------------------------------------------------
local O = ForeverGMPanel
local Spawns = O:Module("Spawns")

Spawns.LINK = { creature = "creature_entry", object = "gameobject_entry" }
Spawns.LOOKUP = { creature = "lookup creature ", object = "lookup object " }
Spawns.displays = {}    -- object entry -> { display = n, model = fdid } once asked

function Spawns.ParseLine(kind, line)
    if type(line) ~= "string" then return nil end
    local id = line:match("|H" .. Spawns.LINK[kind] .. ":(%d+)") or line:match("^%s*(%d+)%s*%-")
    if not id then return nil end
    local name = line:match("|h%[(.-)%]|h") or line:match("%[(.-)%]") or line:match("^%s*%d+%s*%-%s*(.-)%s*$")
    return { id = tonumber(id), name = (name and name ~= "") and name or nil }
end

-- Look `kind` ("creature" or "object") up. cb(results, info): results = { {id, name}, ... };
-- info.direct for a typed number, info.tooShort, info.capped when the server cut the list.
function Spawns:Lookup(kind, text, cb)
    text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local id = text:match("|H" .. Spawns.LINK[kind] .. ":(%d+)") or text:match("^(%d+)$")
    if id then
        cb({ { id = tonumber(id) } }, { direct = true })
        return
    end
    if #text < 2 then
        cb({}, { tooShort = true })
        return
    end
    O.Transport:Run(Spawns.LOOKUP[kind] .. text, function(req)
        local results, seen, capped = {}, {}, false
        for _, line in ipairs(req.lines) do
            local r = Spawns.ParseLine(kind, line)
            if r and not seen[r.id] then
                seen[r.id] = true
                results[#results + 1] = r
            elseif not r and line:lower():find("result") then
                capped = true
            end
        end
        cb(results, { capped = capped, req = req })
    end, { source = "builder", label = "Find " .. kind .. ": " .. text })
end

-- The model FileDataID for an object display id, or nil.
function Spawns.ObjectModel(display)
    return O.Data and O.Data.objectModels and O.Data.objectModels[tonumber(display) or -1]
end

-- An object entry's display and model. cb(info) with info = { display, model, name } (fields nil when the
-- server or the data has none). Asked once per entry, quietly; later calls answer from the cache.
function Spawns:ObjectDisplay(entry, cb)
    entry = tonumber(entry)
    if not entry then return cb({}) end
    local have = self.displays[entry]
    if have then return cb(have) end
    O.Transport:Run("gobject info " .. entry, function(req)
        local info = {}
        for _, line in ipairs(req.lines) do
            info.display = info.display or tonumber(line:match("DisplayID:%s*(%d+)"))
            info.name = info.name or line:match("^Name:%s*(.-)%s*$")
        end
        info.model = info.display and Spawns.ObjectModel(info.display)
        if req.status == "ok" or req.status == "done" then Spawns.displays[entry] = info end
        cb(info)
    end, { source = "builder", label = "Object model " .. entry, quiet = true })
end
