----------------------------------------------------------------------
-- ForeverGMPanel - Builder > Find a creature / Find an object: search, see it, place it.
--
--   left    a search (name, or the entry number), then the results. Before a search, your favorites of
--           that kind.
--   right   the preview: the creature or object turning in a model frame (drag to turn), Favorite, and
--           what to do with it: spawn it (saved, or for now), go to it, list where it spawns. Every button
--           runs a catalog action (Core/Catalog.lua), so the commands are the checked ones, and shows the
--           command it sends.
-- The room entry says which: `kind = "creature"` or `"object"`. Opened with a record ({ id, name }), that
-- one is selected (a favorite's Show button does this).
----------------------------------------------------------------------
local O = ForeverGMPanel
local UI = O.UI
local C = O.Colors
local Spawns = O.Spawns
local Fav = O.Favorites

local ROW_H = 26

-- What each kind's buttons run: catalog action ids, all taking { entry = <entry> }.
local ACTIONS = {
    creature = { { "bd.npcadd", "Spawn here" }, { "bd.npctemp", "Spawn for now" }, { "tr.gocreature", "Go to one" },
                 { "bd.npclist", "Where it spawns" } },
    object   = { { "bd.goadd", "Place here" }, { "bd.gotemp", "Try for 30 seconds" }, { "bd.gogoid", "Go to one" },
                 { "bd.golist", "Where it spawns" } },
}
local NOUN = { creature = "creature", object = "object" }

-- Draw `rec` of `kind` in `model`. Returns what the preview says under it.
function UI:PreviewSpawn(model, kind, rec, done)
    model:ClearModel()
    model.facing = 0
    model:SetFacing(0)
    if kind == "creature" then
        model:SetCreature(rec.id)
        model:Show()
        done("Drag to turn")
        return
    end
    model:Hide()
    done("Asking the server for its model...")
    Spawns:ObjectDisplay(rec.id, function(info)
        if model.showing ~= rec then return end          -- another one was picked meanwhile
        if info.model then
            model:SetModel(info.model)
            model:Show()
            done("Drag to turn")
        elseif info.display then
            done("No model on this client for display " .. info.display .. ".")
        else
            done("The server didn't say what it looks like.")
        end
    end)
end

UI:Screen("spawnpicker", { Build = function(parent)
    local s = CreateFrame("Frame", nil, parent)
    s.rows, s.results, s.kind = {}, {}, "creature"

    ------------------------------------------------------------------ search row
    s.search = UI:Input(s, 300, { placeholder = "Name or entry", onEnter = function() s:Find() end })
    s.search:SetPoint("TOPLEFT", 0, 0)
    local find = UI:Button(s, "Find", 70, "primary", function() s:Find() end)
    find:SetPoint("LEFT", s.search, "RIGHT", 6, 0)
    s.info = UI:Text(s, 11, "caption", C.label)
    s.info:SetPoint("LEFT", find, "RIGHT", 10, 0)
    s.info:SetPoint("RIGHT", s, "RIGHT", 0, 0)

    ------------------------------------------------------------------ results (left)
    local left = UI:Panel(s, "well")
    left:SetPoint("TOPLEFT", 0, -(UI.FIELD + 10))
    left:SetPoint("BOTTOMLEFT", 0, 0)
    left:SetPoint("RIGHT", s, "CENTER", -30, 0)
    s.listTitle = UI:Text(left, nil, "colHeader", C.gold2)
    s.listTitle:SetPoint("TOPLEFT", 10, -8)
    s.scroll, s.child = UI:Scroll(left)
    s.scroll:SetPoint("TOPLEFT", 4, -26)
    s.scroll:SetPoint("BOTTOMRIGHT", -4, 4)
    s.empty = UI:Text(s.child, 12, "body", C.textSoft)
    s.empty:SetPoint("TOPLEFT", 8, -6)
    s.empty:SetPoint("RIGHT", -8, 0)
    s.empty:SetWordWrap(true)

    local function row(i)
        local r = s.rows[i]
        if r then return r end
        r = CreateFrame("Button", nil, s.child)
        r:SetHeight(ROW_H)
        local hl = r:CreateTexture(nil, "BACKGROUND")
        hl:SetTexture("Interface\\Buttons\\WHITE8x8"); hl:SetAllPoints()
        hl:SetVertexColor(C.panel.r, C.panel.g, C.panel.b, 0); r.hl = hl
        r.name = UI:Text(r, 13, "medium", C.text)
        r.name:SetPoint("LEFT", 8, 0)
        r.name:SetPoint("RIGHT", -60, 0)
        r.id = UI:Text(r, 11, "mono", C.labelDim)
        r.id:SetPoint("RIGHT", -8, 0)
        r:SetScript("OnEnter", function(self) if not self.selected then hl:SetVertexColor(C.panel.r, C.panel.g, C.panel.b, 0.9) end end)
        r:SetScript("OnLeave", function(self) if not self.selected then hl:SetVertexColor(C.panel.r, C.panel.g, C.panel.b, 0) end end)
        r:SetScript("OnClick", function(self) s:Select(self.rec) end)
        s.rows[i] = r
        return r
    end

    function s:PaintRow(r)
        r.name:SetText(r.rec.name or (NOUN[self.kind]:gsub("^%l", string.upper) .. " " .. r.rec.id))
        r.id:SetText(r.rec.id)
        r.selected = self.selected ~= nil and self.selected.id == r.rec.id
        r.hl:SetVertexColor(C.wood.r, C.wood.g, C.wood.b, r.selected and 1 or 0)
    end

    function s:ShowList(list, title, emptyText)
        self.results = list
        self.listTitle:SetText(title)
        for i, rec in ipairs(list) do
            local r = row(i)
            r.rec = rec
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
            r:SetPoint("RIGHT", self.child, "RIGHT", 0, 0)
            self:PaintRow(r)
            r:Show()
        end
        for i = #list + 1, #self.rows do self.rows[i]:Hide() end
        self.empty:SetText(emptyText or "")
        self.empty:SetShown(#list == 0)
        self.scroll:SetContentHeight(math.max(#list * ROW_H, 40))
        self.scroll:ScrollToTop()
    end

    function s:ShowFavorites()
        self:ShowList(Fav:List(self.kind), "Favorite " .. NOUN[self.kind] .. "s",
            "Search for any " .. NOUN[self.kind] .. " by name, or type its entry number.\n\n" ..
            "Pick one to see it, star it with Add favorite, and spawn it where you stand.")
    end

    function s:Find()
        local text = self.search:GetText()
        if text == "" then return self:ShowFavorites() end
        self.info:SetText("Searching...")
        Spawns:Lookup(self.kind, text, function(results, info)
            if info.tooShort then
                self.info:SetText("Type at least two letters.")
                return
            end
            local n = #results
            self.info:SetText(info.direct and "" or (n == 0 and ("No " .. NOUN[self.kind] .. " found.") or
                (string.format("%d found", n) .. (info.capped and " (the server stopped at its limit; be more specific)" or ""))))
            self:ShowList(results, NOUN[self.kind]:gsub("^%l", string.upper) .. "s", "Nothing matched.")
            if n == 1 then self:Select(results[1]) end
        end)
    end

    ------------------------------------------------------------------ preview and actions (right)
    local right = UI:Panel(s, "panel")
    right:SetPoint("TOPLEFT", s, "TOP", -22, -(UI.FIELD + 10))
    right:SetPoint("BOTTOMRIGHT", 0, 0)
    s.right = right

    s.star = UI:StarButton(right, "creature", function() return s.selected end)
    s.star:SetPoint("TOPRIGHT", -10, -8)
    s.pTitle = UI:Text(right, 15, "sectionTitle", C.gold)
    s.pTitle:SetPoint("TOPLEFT", 12, -12)
    s.pTitle:SetPoint("RIGHT", s.star, "LEFT", -8, 0)

    local model = CreateFrame("PlayerModel", nil, right)
    model:SetPoint("TOPLEFT", 8, -36)
    model:SetPoint("RIGHT", right, "RIGHT", -8, 0)
    model:SetHeight(240)
    model:EnableMouse(true)
    model:SetScript("OnMouseDown", function(self) self.turning = GetCursorPosition() end)
    model:SetScript("OnMouseUp", function(self) self.turning = nil end)
    model:SetScript("OnUpdate", function(self)
        if not self.turning then return end
        local x = GetCursorPosition()
        self.facing = (self.facing or 0) + (x - self.turning) * 0.02
        self.turning = x
        self:SetFacing(self.facing)
    end)
    model:Hide()
    s.model = model
    s.modelNote = UI:Text(right, 10, "caption", C.labelDim)
    s.modelNote:SetPoint("TOP", right, "TOPLEFT", 0, -280)
    s.modelNote:SetPoint("LEFT", right, "LEFT", 12, 0)
    s.modelNote:SetPoint("RIGHT", right, "RIGHT", -12, 0)

    s.buttons = {}
    for i = 1, 4 do
        local b = UI:Button(right, "", 150, i == 1 and "primary" or "dark", function(self) s:RunAction(self.actionId) end)
        b:SetPoint("TOPLEFT", right, "TOPLEFT", 12 + ((i - 1) % 2) * 160, -300 - math.floor((i - 1) / 2) * (UI.FIELD + 6))
        s.buttons[i] = b
    end
    s.cmd = UI:Text(right, 11, "mono", C.labelDim)
    s.cmd:SetPoint("TOPLEFT", right, "TOPLEFT", 12, -300 - 2 * (UI.FIELD + 6) - 4)
    s.cmd:SetPoint("RIGHT", right, "RIGHT", -12, 0)
    s.result = UI:Text(right, 11, "body", C.textSoft)
    s.result:SetPoint("TOPLEFT", s.cmd, "BOTTOMLEFT", 0, -6)
    s.result:SetPoint("RIGHT", right, "RIGHT", -12, 0)
    s.result:SetWordWrap(true)

    function s:Command(actionId)
        if not self.selected then return nil, "Pick a " .. NOUN[self.kind] .. " on the left." end
        return O.Catalog:Render(O.Catalog.byId[actionId], { entry = tostring(self.selected.id) })
    end

    function s:RunAction(actionId)
        local cmd, why = self:Command(actionId)
        if not cmd then self.result:SetText(why); return end
        local action = O.Catalog.byId[actionId]
        self.cmd:SetText("." .. cmd)
        self.result:SetText("Sending...")
        local function go()
            O.Transport:Run(cmd, function(req)
                local _, word = UI:StatusInk(req.status)
                s.result:SetText(O:ColorCode(UI:StatusColor(req.status)) .. word .. "|r  " .. (req.lines[1] or ""))
            end, { source = "builder", label = action.label })
        end
        if action.danger and O:Setting("confirmDanger") then UI:Confirm(action.label .. "?\n\n|cffffd100." .. cmd .. "|r", go) else go() end
    end

    function s:Select(rec)
        self.selected = rec
        self.model.showing = rec
        for _, r in ipairs(self.rows) do if r:IsShown() and r.rec then self:PaintRow(r) end end
        self.star:Refresh()
        for _, b in ipairs(self.buttons) do b:SetEnabled(rec ~= nil) end
        self.cmd:SetText(rec and ("." .. (self:Command(self.buttons[1].actionId) or "")) or "")
        self.result:SetText("")
        if not rec then
            self.pTitle:SetText("Pick a " .. NOUN[self.kind])
            self.model:Hide()
            self.modelNote:SetText("")
            return
        end
        self.pTitle:SetText(rec.name or (NOUN[self.kind] .. " " .. rec.id))
        UI:PreviewSpawn(self.model, self.kind, rec, function(note) s.modelNote:SetText(note) end)
    end

    function s:OnOpen(entry, rec)
        if not self.kindSet then
            self.kindSet = true
            self.kind = entry.kind or "creature"
            self.star.kind = self.kind
            self.search:SetPlaceholder(NOUN[self.kind]:gsub("^%l", string.upper) .. " name or entry")
            for i, a in ipairs(ACTIONS[self.kind]) do
                self.buttons[i].actionId = a[1]
                self.buttons[i]:SetLabel(a[2])
            end
            self:ShowFavorites()
            self:Select(nil)
        end
        if rec and rec.id then
            self:Select({ id = tonumber(rec.id), name = rec.name })
        end
    end

    O:Listen("FAVORITES_CHANGED", function(k)
        if k == s.kind and s:IsVisible() and s.search:GetText() == "" then s:ShowFavorites() end
    end)
    return s
end })
