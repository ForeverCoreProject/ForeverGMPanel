----------------------------------------------------------------------
-- ForeverGMPanel - Desk > Tickets.
--   top     which tickets (all, bugs, complaints, suggestions), hide tickets other GMs have, refresh
--   left    the list: unread tickets bright with a gold mark, read ones dimmed, yours in green; click a
--           column's name to sort by it (again to reverse)
--   right   the open ticket: who, how old, who has it, the player's message and the GM comment, then
--           assign to me / to someone, unassign, comment, close, and the player's card, go to, summon,
--           whisper. Opening a ticket marks it read.
----------------------------------------------------------------------
local O = ForeverGMPanel
local UI = O.UI
local C = O.Colors
local Tickets = O.Tickets

local ROW_H = 26
local COLS = {   -- key, label, x, width
    { key = "id",       label = "#",        x = 10,  w = 30 },
    { key = "kind",     label = "Type",     x = 42,  w = 72 },
    { key = "player",   label = "Player",   x = 116, w = 100 },
    { key = "age",      label = "Age",      x = 218, w = 64 },
    { key = "assigned", label = "Assigned", x = 284, w = 88 },
}

UI:Screen("tickets", { Build = function(parent)
    local s = CreateFrame("Frame", nil, parent)
    s.rows, s.kind, s.sort, s.desc, s.hideOthers = {}, "all", "age", false, false

    ------------------------------------------------------------------ toolbar
    s.kindChoice = UI:Choice(s, { { value = "all", label = "All" }, { value = "bug", label = "Bugs" },
                                  { value = "complaint", label = "Complaints" }, { value = "suggestion", label = "Suggestions" } },
        "all", function(v) s.kind = v; s:PaintList() end, true)
    s.kindChoice:SetPoint("TOPLEFT", 0, 0)
    s.othersBtn = UI:Button(s, "Hide others' tickets", 140, "darkpill", function(self)
        s.hideOthers = not s.hideOthers
        self:SetSelected(s.hideOthers)
        s:PaintList()
    end)
    s.othersBtn:SetHeight(UI.FIELD - 2)
    s.othersBtn:SetPoint("LEFT", s.kindChoice, "RIGHT", 10, 0)
    local refresh = UI:Button(s, "Refresh", 80, "dark", function() s.status:SetText("Refreshing..."); Tickets:Refresh() end)
    refresh:SetPoint("TOPRIGHT", 0, 0)
    s.status = UI:Text(s, 11, "caption", C.label)
    s.status:SetPoint("LEFT", s.othersBtn, "RIGHT", 10, 0)
    s.status:SetPoint("RIGHT", refresh, "LEFT", -10, 0)

    ------------------------------------------------------------------ list
    local left = UI:Panel(s, "well")
    left:SetPoint("TOPLEFT", 0, -(UI.FIELD + 10))
    left:SetPoint("BOTTOMLEFT", 0, 0)
    left:SetWidth(380)
    s.left = left
    s.headers = {}
    for _, col in ipairs(COLS) do
        local h = CreateFrame("Button", nil, left)
        h:SetPoint("TOPLEFT", col.x, -6)
        h:SetSize(col.w, 18)
        h.text = UI:Text(h, nil, "colHeader", C.gold2)
        h.text:SetPoint("LEFT", 0, 0)
        h.col = col
        h:SetScript("OnClick", function()
            if s.sort == col.key then s.desc = not s.desc else s.sort, s.desc = col.key, false end
            s:PaintList()
        end)
        h:SetScript("OnEnter", function(self) self.text:SetTextColor(C.gold.r, C.gold.g, C.gold.b) end)
        h:SetScript("OnLeave", function(self) self.text:SetTextColor(C.gold2.r, C.gold2.g, C.gold2.b) end)
        s.headers[#s.headers + 1] = h
    end
    local headLine = UI:Line(left, C.lineHi)
    headLine:SetPoint("TOPLEFT", 6, -26)
    headLine:SetPoint("TOPRIGHT", -6, -26)
    s.scroll, s.child = UI:Scroll(left)
    s.scroll:SetPoint("TOPLEFT", 4, -30)
    s.scroll:SetPoint("BOTTOMRIGHT", -4, 4)
    s.empty = UI:Text(s.child, 12, "body", C.textSoft)
    s.empty:SetPoint("TOPLEFT", 8, -8)
    s.empty:SetPoint("RIGHT", -8, 0)
    s.empty:SetWordWrap(true)

    local function row(i)
        local r = s.rows[i]
        if r then return r end
        r = CreateFrame("Button", nil, s.child)
        r:SetHeight(ROW_H)
        r.bg = r:CreateTexture(nil, "BACKGROUND")
        r.bg:SetTexture("Interface\\Buttons\\WHITE8x8")
        r.bg:SetAllPoints()
        r.dot = O.Style:Texture(r, "disc", "ARTWORK", 1)
        r.dot:SetSize(6, 6)
        r.dot:SetPoint("LEFT", 1, 0)
        r.dot:SetVertexColor(C.gold.r, C.gold.g, C.gold.b, 1)
        r.cells = {}
        for _, col in ipairs(COLS) do
            local fs = UI:Text(r, 12, "body", C.text)
            fs:SetPoint("LEFT", col.x - 4, 0)
            fs:SetWidth(col.w)
            r.cells[col.key] = fs
        end
        r:SetScript("OnClick", function(self) s:Open(self.ticket) end)
        r:SetScript("OnEnter", function(self) self.hover = true; s:PaintRow(self) end)
        r:SetScript("OnLeave", function(self) self.hover = false; s:PaintRow(self) end)
        s.rows[i] = r
        return r
    end

    function s:PaintRow(r)
        local t = r.ticket
        local read = Tickets:IsRead(t)
        local sel = self.open and self.open.key == t.key
        local a = sel and 1 or (r.hover and 0.9 or 0)
        local bgc = sel and C.wood or C.panel
        r.bg:SetVertexColor(bgc.r, bgc.g, bgc.b, a)
        r.dot:SetShown(not read)
        local ink = sel and C.gold or (read and C.textSoft or C.text)
        local role = read and "body" or "medium"
        local me = UnitName("player")
        r.cells.id:SetText(t.id)
        r.cells.kind:SetText(Tickets.LABEL[t.kind])
        r.cells.player:SetText(t.player or "?")
        r.cells.age:SetText(t.age or "")
        r.cells.assigned:SetText(t.assigned or "")
        for key, fs in pairs(r.cells) do
            O:ApplyFont(fs, 12, role)
            local c = ink
            if key == "assigned" and t.assigned then c = (t.assigned == me) and C.ok or C.warn end
            if key == "kind" and not sel then c = read and C.labelDim or C.label end
            fs:SetTextColor(c.r, c.g, c.b)
        end
    end

    function s:PaintList()
        for _, h in ipairs(self.headers) do
            local mark = self.sort == h.col.key and (self.desc and " \226\150\190" or " \226\150\180") or ""
            h.text:SetText(h.col.label .. mark)
        end
        local list = Tickets:Sorted({ kind = self.kind, sort = self.sort, desc = self.desc, hideOthers = self.hideOthers })
        for i, t in ipairs(list) do
            local r = row(i)
            r.ticket = t
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
            r:SetPoint("RIGHT", self.child, "RIGHT", 0, 0)
            self:PaintRow(r)
            r:Show()
        end
        for i = #list + 1, #self.rows do self.rows[i]:Hide() end
        local denied = {}
        for _, kind in ipairs(Tickets.TYPES) do if Tickets.denied[kind] then denied[#denied + 1] = Tickets.LABEL[kind]:lower() end end
        if #list == 0 then
            if not Tickets.loaded then
                self.empty:SetText("Loading tickets...")
            elseif #denied == #Tickets.TYPES then
                self.empty:SetText("The server won't list tickets for this account. It needs the ticket permissions (RBAC).")
            else
                self.empty:SetText("No open tickets" .. (self.kind ~= "all" and (" of this type") or "") .. ". Nice.")
            end
        end
        self.empty:SetShown(#list == 0)
        self.scroll:SetContentHeight(math.max(#list * ROW_H, 40))
        local n, unread, mine = Tickets:Count()
        local polled = O.Transport.mode == "addon" and "  \194\183  updates every minute" or ""
        self.status:SetText(string.format("%d open  \194\183  %d unread  \194\183  %d yours", n, unread, mine) .. polled)
    end

    ------------------------------------------------------------------ the open ticket
    local right = UI:Panel(s, "panel")
    right:SetPoint("TOPLEFT", left, "TOPRIGHT", 12, 0)
    right:SetPoint("BOTTOMRIGHT", 0, 0)
    s.right = right

    s.title = UI:Text(right, 15, "sectionTitle", C.gold)
    s.title:SetPoint("TOPLEFT", 12, -12)
    s.title:SetPoint("RIGHT", -12, 0)
    s.meta = UI:Text(right, 12, "body", C.textSoft)
    s.meta:SetPoint("TOPLEFT", s.title, "BOTTOMLEFT", 0, -4)
    s.meta:SetPoint("RIGHT", -12, 0)

    local note = UI:Card(right)
    note:SetPoint("TOPLEFT", 10, -56)
    note:SetPoint("RIGHT", -10, 0)
    note:SetHeight(150)
    s.note = note
    s.noteScroll, s.noteChild = UI:Scroll(note)
    s.noteScroll:SetPoint("TOPLEFT", 10, -8)
    s.noteScroll:SetPoint("BOTTOMRIGHT", -6, 8)
    s.message = UI:Text(s.noteChild, 13, "reading", C.paperInk)
    s.message:SetPoint("TOPLEFT", 0, 0)
    s.message:SetWordWrap(true)
    s.message:SetJustifyV("TOP")
    s.noteScroll:HookScript("OnSizeChanged", function() s:SizeMessage() end)

    s.commentLabel = UI:Text(right, 11, "caption", C.label)
    s.commentLabel:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 2, -8)
    s.commentLabel:SetText("GM comment")
    s.comment = UI:Input(right, 200, { placeholder = "Visible to GMs, not to the player",
        onEnter = function() s:Do("comment", s.comment:GetText()) end })
    s.comment:SetPoint("TOPLEFT", s.commentLabel, "BOTTOMLEFT", -2, -3)
    s.comment:SetPoint("RIGHT", right, "RIGHT", -110, 0)
    local saveComment = UI:Button(right, "Save", 88, "dark", function() s:Do("comment", s.comment:GetText()) end)
    saveComment:SetPoint("LEFT", s.comment, "RIGHT", 6, 0)

    -- The ticket's own actions.
    local acts = CreateFrame("Frame", nil, right)
    acts:SetPoint("TOPLEFT", s.comment, "BOTTOMLEFT", 0, -12)
    acts:SetPoint("RIGHT", -10, 0)
    acts:SetHeight(UI.FIELD * 4 + 30)
    s.assignMe = UI:Button(acts, "Assign to me", 110, "primary", function() s:Do("assign", UnitName("player")) end)
    s.assignMe:SetPoint("TOPLEFT", 0, 0)
    s.unassign = UI:Button(acts, "Unassign", 90, "dark", function() s:Do("unassign") end)
    s.unassign:SetPoint("LEFT", s.assignMe, "RIGHT", 6, 0)
    s.closeBtn = UI:Button(acts, "Close ticket", 100, "danger", function()
        local t = s.open
        if not t then return end
        local run = function() s:Do("close") end
        if O:Setting("confirmDanger") then
            UI:Confirm(string.format("Close %s ticket %d from %s?\n\n|cffffd100.%s|r", Tickets.LABEL[t.kind]:lower(), t.id,
                t.player or "?", Tickets.Command(t, "close")), run)
        else
            run()
        end
    end)
    s.closeBtn:SetPoint("LEFT", s.unassign, "RIGHT", 6, 0)

    s.assignTo = UI:Input(acts, 150, { placeholder = "Another GM's name", onEnter = function(t) s:Do("assign", t) end })
    s.assignTo:SetPoint("TOPLEFT", s.assignMe, "BOTTOMLEFT", 0, -8)
    local assignBtn = UI:Button(acts, "Assign to them", 120, "dark", function() s:Do("assign", s.assignTo:GetText()) end)
    assignBtn:SetPoint("LEFT", s.assignTo, "RIGHT", 6, 0)

    -- The player who wrote it.
    s.playerBtns = {}
    local function pbtn(label, fn)
        local b = UI:Button(acts, label, 80, "darkpill", fn)
        UI:FitButton(b, 70)
        b:SetHeight(UI.FIELD - 2)
        s.playerBtns[#s.playerBtns + 1] = b
        return b
    end
    local card = pbtn("Player card", function() if s.open then O.Window:OpenPlayer(s.open.player) end end)
    card:SetPoint("TOPLEFT", s.assignTo, "BOTTOMLEFT", 0, -10)
    local goTo = pbtn("Go to", function() if s.open then O.Transport:Run("appear " .. s.open.player, nil, { source = "tickets", label = "Go to ticket's player" }) end end)
    goTo:SetPoint("LEFT", card, "RIGHT", 4, 0)
    local summon = pbtn("Summon", function() if s.open then O.Transport:Run("summon " .. s.open.player, nil, { source = "tickets", label = "Summon ticket's player" }) end end)
    summon:SetPoint("LEFT", goTo, "RIGHT", 4, 0)
    local whisper = pbtn("Whisper", function()
        if not s.open then return end
        local tell = (ChatFrameUtil and ChatFrameUtil.SendTell) or ChatFrame_SendTell
        if tell then tell(s.open.player) end
    end)
    whisper:SetPoint("TOPLEFT", card, "BOTTOMLEFT", 0, -6)
    local unread = pbtn("Mark unread", function() if s.open then Tickets:MarkRead(s.open, false) end end)
    unread:SetPoint("LEFT", whisper, "RIGHT", 4, 0)

    s.result = UI:Text(right, 12, "body", C.textSoft)
    s.result:SetPoint("BOTTOMLEFT", 12, 10)
    s.result:SetPoint("RIGHT", -12, 0)
    s.result:SetWordWrap(true)

    function s:SizeMessage()
        local w = self.noteScroll:ContentWidth()
        self.message:SetWidth(w)
        self.noteScroll:SetContentHeight(math.ceil(self.message:GetStringHeight()) + 4)
    end

    function s:PaintOpen()
        local t = self.open
        local has = t ~= nil
        for _, b in ipairs({ self.assignMe, self.unassign, self.closeBtn, assignBtn, saveComment }) do b:SetEnabled(has) end
        for _, b in ipairs(self.playerBtns) do b:SetEnabled(has) end
        self.note:SetShown(has)
        if not t then
            self.title:SetText("Choose a ticket")
            self.meta:SetText("Unread tickets have a gold mark. Opening one marks it read.")
            return
        end
        local me = UnitName("player")
        self.title:SetText(string.format("%s #%d", Tickets.LABEL[t.kind], t.id))
        local who = t.assigned and ("assigned to " .. (t.assigned == me and "you" or t.assigned)) or "not assigned"
        self.meta:SetText(string.format("From %s  \194\183  %s ago  \194\183  %s", t.player or "?", t.age or "?", who))
        self.assignMe:SetEnabled(t.assigned ~= me)
        self.unassign:SetEnabled(t.assigned ~= nil)
        if t.message then
            self.message:SetText(t.message ~= "" and t.message or "(no text)")
        elseif t.viewError then
            self.message:SetText(t.viewError)
        else
            self.message:SetText("Loading the message...")
        end
        self:SizeMessage()
        if not self.comment.edit:HasFocus() then self.comment:SetText(t.comment or "") end
    end

    function s:Open(t)
        self.open = t
        self.result:SetText("")
        if t then
            Tickets:MarkRead(t, true)
            if not t.viewed then Tickets:View(t) end
        end
        self:PaintList()
        self:PaintOpen()
    end

    function s:Do(action, arg)
        local t = self.open
        if not t then return end
        self.result:SetText("Sending...")
        Tickets:Act(t, action, arg, function(ok, err)
            if ok then
                local done = { assign = "Assigned.", unassign = "Unassigned.", comment = "Comment saved.", close = "Closed." }
                s.result:SetText(O:ColorCode(C.ok) .. (done[action] or "Done.") .. "|r")
                if action == "close" then s.open = nil end
                if action == "assign" then s.assignTo:SetText("") end
            else
                s.result:SetText(O:ColorCode(C.danger) .. (err or "That didn't work.") .. "|r")
            end
            s:PaintOpen()
        end)
    end

    function s:OnOpen()
        Tickets:Refresh()
        self:PaintList()
        self:PaintOpen()
    end

    O:Listen("TICKETS_CHANGED", function()
        if not s:IsVisible() then return end
        -- The open ticket may have been replaced by the refresh: follow it by key.
        if s.open then s.open = Tickets.list[s.open.key] end
        s:PaintList()
        s:PaintOpen()
    end)
    return s
end })
