----------------------------------------------------------------------
-- ForeverGMPanel - Search: type what you want to do ("ban", "fly", "teleport", "reload loot") and the matching
-- actions appear as cards you can run right here. Each card says which room it lives in. Favorites whose
-- name or id match show above the cards as buttons that open them.
----------------------------------------------------------------------
local O = ForeverGMPanel
local UI = O.UI
local C = O.Colors

UI:Screen("search", { Build = function(parent)
    local s = CreateFrame("Frame", nil, parent)
    s.box = UI:Input(s, 400, { placeholder = "What do you want to do? ban, fly, teleport, money, reload...",
        onChange = function(t) s:Update(t) end, onEnter = function() s.box:ClearFocus() end })
    s.box:SetPoint("TOPLEFT", 0, 0)
    s.box:SetPoint("RIGHT", s, "RIGHT", -8, 0)
    s.count = UI:Text(s, 11, "caption", C.label)
    s.count:SetPoint("TOPLEFT", s.box, "BOTTOMLEFT", 2, -6)

    -- Matching favorites, one row of buttons.
    local MAX_FAVS = 6
    s.favs, s.favRow = {}, CreateFrame("Frame", nil, s)
    s.favRow:SetPoint("TOPLEFT", 0, -(UI.FIELD + 24))
    s.favRow:SetPoint("RIGHT", s, "RIGHT", -8, 0)
    s.favRow:SetHeight(UI.FIELD)

    s.list = UI:ActionList(s, {})
    s.list:SetPoint("BOTTOMRIGHT", 0, 0)

    function s:ShowFavorites(t)
        local found = O.Favorites:Search(t)
        local x = 0
        for i = 1, math.max(#found, #self.favs) do
            local it = i <= MAX_FAVS and found[i]
            local b = self.favs[i]
            if it then
                if not b then
                    b = UI:Button(self.favRow, "", 120, "darkpill", function(btn) UI:OpenFavorite(btn.kind, btn.rec) end)
                    self.favs[i] = b
                end
                b.kind, b.rec = it.kind, it.rec
                b:SetLabel(O.Favorites.LABEL[it.kind] .. ": " .. it.rec.name)
                UI:FitButton(b, 80)
                b:ClearAllPoints()
                b:SetPoint("LEFT", self.favRow, "LEFT", x, 0)
                x = x + b:GetWidth() + 4
                b:Show()
            elseif b then
                b:Hide()
            end
        end
        local shown = #found > 0
        self.favRow:SetShown(shown)
        self.list:ClearAllPoints()
        self.list:SetPoint("TOPLEFT", 0, -(UI.FIELD + 26 + (shown and UI.FIELD + 6 or 0)))
        self.list:SetPoint("BOTTOMRIGHT", 0, 0)
        return found
    end

    function s:Update(t)
        self:ShowFavorites(t)
        local found = O.Catalog:Search(t)
        local n = #found
        if (t or "") == "" then
            self.count:SetText(string.format("%d actions to search. The Console runs anything not listed.", #O.Catalog.actions))
        else
            local rooms = {}
            for _, a in ipairs(found) do rooms[a.room] = true end
            self.count:SetText(n == 0 and "Nothing matched. Try another word, or run the command in the Console."
                or string.format("%d action%s", n, n == 1 and "" or "s"))
        end
        self.list:SetActions(found, (t or "") ~= "" and "" or nil)
    end

    function s:Focus(query)
        if query and query ~= "" then self.box:SetText(query) end
        self:Update(self.box:GetText())
        self.box:SetFocus()
    end
    return s
end })
