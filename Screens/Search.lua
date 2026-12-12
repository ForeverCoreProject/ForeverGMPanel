----------------------------------------------------------------------
-- Overseer - Search: type what you want to do ("ban", "fly", "teleport", "reload loot") and the matching
-- actions appear as cards you can run right here. Each card says which room it lives in.
----------------------------------------------------------------------
local O = Overseer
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

    s.list = UI:ActionList(s, {})
    s.list:SetPoint("TOPLEFT", 0, -(UI.FIELD + 26))
    s.list:SetPoint("BOTTOMRIGHT", 0, 0)

    function s:Update(t)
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
