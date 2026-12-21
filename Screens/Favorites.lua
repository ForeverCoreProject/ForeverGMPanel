----------------------------------------------------------------------
-- ForeverGMPanel - Favorites: the players, items, creatures, objects and places you starred, in each room that
-- deals with them (a room entry names its kinds: `kinds = { "player" }`), and all of them on the Desk.
--
-- A row: the name, what it is, its id, the thing you'd do with it (open the player card, gift the item,
-- show the creature or object, teleport to the place) and Remove. The box on top stars something by name
-- or id without going looking for it first.
----------------------------------------------------------------------
local O = ForeverGMPanel
local UI = O.UI
local C = O.Colors
local Fav = O.Favorites

local ROW_H = 30

-- What opening a favorite does, and the button that says so.
UI.FAVORITE_OPEN = {
    player   = { label = "Player card", run = function(rec) O.Window:OpenPlayer(rec.name) end },
    item     = { label = "Gift", run = function(rec) O.Window:Open("items", "gift", rec) end },
    creature = { label = "Show", run = function(rec) O.Window:Open("builder", "creatures", rec) end },
    object   = { label = "Show", run = function(rec) O.Window:Open("builder", "objects", rec) end },
    place    = { label = "Teleport", run = function(rec)
        O.Transport:Run("tele " .. rec.name, nil, { source = "favorites", label = "Teleport to " .. rec.name })
    end },
}

function UI:OpenFavorite(kind, rec)
    local how = self.FAVORITE_OPEN[kind]
    if how and rec then how.run(rec) end
end

UI:Screen("favorites", { Build = function(parent)
    local s = CreateFrame("Frame", nil, parent)
    s.rows, s.kinds = {}, { "player" }

    s.title = UI:Text(s, 15, "sectionTitle", C.gold)
    s.title:SetPoint("TOPLEFT", 0, 0)

    -- Star by name or id.
    s.add = UI:Input(s, 220, { placeholder = "Name or id to add", onEnter = function() s:AddTyped() end })
    s.addBtn = UI:Button(s, "Add", 70, "primary", function() s:AddTyped() end)
    s.info = UI:Text(s, 11, "caption", C.label)

    local well = UI:Panel(s, "well")
    well:SetPoint("TOPLEFT", 0, -(24 + UI.FIELD + 12))
    well:SetPoint("BOTTOMRIGHT", 0, 0)
    s.scroll, s.child = UI:Scroll(well)
    s.scroll:SetPoint("TOPLEFT", 4, -4)
    s.scroll:SetPoint("BOTTOMRIGHT", -4, 4)
    s.empty = UI:Text(s.child, 12, "body", C.textSoft)
    s.empty:SetPoint("TOPLEFT", 8, -6)
    s.empty:SetPoint("RIGHT", -8, 0)
    s.empty:SetWordWrap(true)

    local function row(i)
        local r = s.rows[i]
        if r then return r end
        r = CreateFrame("Frame", nil, s.child)
        r:SetHeight(ROW_H)
        r.name = UI:Text(r, 13, "medium", C.text)
        r.name:SetPoint("LEFT", 8, 0)
        r.kind = UI:Text(r, 11, "caption", C.label)
        r.id = UI:Text(r, 11, "mono", C.labelDim)
        r.remove = UI:Button(r, "Remove", 76, "dark", function() Fav:Remove(r.fkind, r.rec.id) end)
        r.remove:SetPoint("RIGHT", -6, 0)
        r.open = UI:Button(r, "", 96, "darkpill", function() UI:OpenFavorite(r.fkind, r.rec) end)
        r.open:SetPoint("RIGHT", r.remove, "LEFT", -6, 0)
        r.id:SetPoint("RIGHT", r.open, "LEFT", -10, 0)
        r.kind:SetPoint("RIGHT", r.id, "LEFT", -10, 0)
        r.name:SetPoint("RIGHT", r.kind, "LEFT", -10, 0)
        s.rows[i] = r
        return r
    end

    function s:Rows()
        local out = {}
        for _, kind in ipairs(self.kinds) do
            for _, rec in ipairs(Fav:List(kind)) do out[#out + 1] = { kind = kind, rec = rec } end
        end
        return out
    end

    function s:Refresh()
        local list = self:Rows()
        for i, it in ipairs(list) do
            local r = row(i)
            r.fkind, r.rec = it.kind, it.rec
            r.name:SetText(it.rec.name)
            r.kind:SetText(#self.kinds > 1 and Fav.LABEL[it.kind] or "")
            r.id:SetText((Fav.NUMERIC[it.kind]) and tostring(it.rec.id) or "")
            r.open:SetLabel(UI.FAVORITE_OPEN[it.kind].label)
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
            r:SetPoint("RIGHT", self.child, "RIGHT", 0, 0)
            r:Show()
        end
        for i = #list + 1, #self.rows do self.rows[i]:Hide() end
        self.empty:SetText(#list == 0 and "Nothing starred yet. Use Add favorite where you find something, or type it above." or "")
        self.empty:SetShown(#list == 0)
        self.scroll:SetContentHeight(math.max(#list * ROW_H, 40))
    end

    function s:AddKind()
        return self.kindChoice and self.kindChoice.GetValue and self.kindChoice:GetValue() or self.kinds[1]
    end

    function s:AddTyped()
        local kind = self:AddKind()
        local text = self.add:GetText()
        local id = Fav.Id(kind, text)
        if id == nil then
            self.info:SetText(Fav.NUMERIC[kind] and "Type the entry number." or "Type a name.")
            return
        end
        local name = not Fav.NUMERIC[kind] and id or nil
        if kind == "item" and O.Items then name = O.Items.Info(id).name end
        Fav:Add(kind, { id = id, name = name })
        self.add:SetText("")
        self.info:SetText("")
    end

    function s:OnOpen(entry)
        self.kinds = entry.kinds or Fav.KINDS
        self.title:SetText(entry.title or "Favorites")
        if self.built then return self:Refresh() end
        self.built = true                       -- a screen serves one room entry, so its kinds never change
        -- One kind: add to it. Several: choose which.
        local opts = {}
        for _, k in ipairs(self.kinds) do opts[#opts + 1] = { value = k, label = Fav.LABEL[k] } end
        self.kindChoice = #opts > 1 and UI:Choice(self, opts, opts[1].value, nil, true) or CreateFrame("Frame", nil, self)
        self.kindChoice:SetPoint("TOPLEFT", 0, -26)
        self.add:ClearAllPoints()
        if #opts > 1 then self.add:SetPoint("LEFT", self.kindChoice, "RIGHT", 10, 0) else self.add:SetPoint("TOPLEFT", 0, -26) end
        self.addBtn:ClearAllPoints()
        self.addBtn:SetPoint("LEFT", self.add, "RIGHT", 6, 0)
        self.info:ClearAllPoints()
        self.info:SetPoint("LEFT", self.addBtn, "RIGHT", 10, 0)
        self:Refresh()
    end

    O:Listen("FAVORITES_CHANGED", function() if s:IsVisible() then s:Refresh() end end)
    return s
end })
