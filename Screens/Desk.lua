----------------------------------------------------------------------
-- ForeverGMPanel - Desk > Overview: the home screen.
--   Connection    how ForeverGMPanel reaches the server, and a button to test again
--   Quick toggles GM mode, visible, fly, god, whispers: on/off with the state last set
--   Shortcuts     the screens used most
--   Recent        the last commands and how they ended
----------------------------------------------------------------------
local O = ForeverGMPanel
local UI = O.UI
local C = O.Colors

local TOGGLES = {
    { id = "me.gm", label = "GM mode" }, { id = "me.visible", label = "Visible" }, { id = "me.fly", label = "Fly" },
    { id = "me.god", label = "God mode" }, { id = "me.whispers", label = "Whispers" }, { id = "me.cooldown", label = "No cooldowns" },
}

local SHORTCUTS = {
    { label = "Tickets",        room = "desk",       entry = "tickets" },
    { label = "Gift an item",   room = "items",      entry = "gift" },
    { label = "Player card",    room = "players",    entry = "card" },
    { label = "Teleport",       room = "travel",     entry = "go" },
    { label = "Spawn",          room = "builder",    entry = "npc" },
    { label = "Discipline",     room = "moderation", entry = "discipline" },
    { label = "Announce",       room = "world",      entry = "messages" },
    { label = "Command log",    room = "console" },
}

UI:Screen("desk", { Build = function(parent)
    local s = CreateFrame("Frame", nil, parent)

    -- Connection --------------------------------------------------------
    local conn = UI:Card(s, "Connection")
    conn:SetPoint("TOPLEFT", 0, 0)
    conn:SetPoint("RIGHT", s, "CENTER", -6, 0)
    conn:SetHeight(112)
    s.connText = UI:Text(conn.body, 13, "body", C.paperInk)
    s.connText:SetPoint("TOPLEFT", 0, 0)
    s.connText:SetPoint("RIGHT", 0, 0)
    s.connText:SetWordWrap(true)
    local again = UI:Button(conn.body, "Test again", 100, "quiet", function() O.Transport:Probe(true) end)
    again:SetPoint("BOTTOMLEFT", 0, 0)
    local help = UI:Text(conn.body, 11, "caption", C.paperSoft)
    help:SetPoint("LEFT", again, "RIGHT", 10, 0)
    help:SetPoint("RIGHT", 0, 0)
    help:SetWordWrap(true)
    s.connHelp = help

    -- Quick toggles ---------------------------------------------------------
    local tog = UI:Card(s, "Quick toggles")
    tog:SetPoint("TOPLEFT", s, "TOP", 6, 0)
    tog:SetPoint("RIGHT", 0, 0)
    tog:SetHeight(112)
    s.toggles = {}
    for i, t in ipairs(TOGGLES) do
        local col, rowi = (i - 1) % 3, math.floor((i - 1) / 3)
        local b = UI:Button(tog.body, t.label, 100, "pill", function() O.State:Flip(t.id) end)
        b:SetPoint("TOPLEFT", col * 106, -rowi * (UI.FIELD + 6))
        b.actionId = t.id
        s.toggles[#s.toggles + 1] = b
    end
    local togHint = UI:Text(tog.body, 11, "caption", C.paperSoft)
    togHint:SetPoint("BOTTOMLEFT", 0, 0)
    togHint:SetPoint("RIGHT", 0, 0)
    togHint:SetText("Lit = on. Unlit and dim = not set since you logged in.")

    -- Shortcuts ---------------------------------------------------------
    local sc = UI:Card(s, "Go to")
    sc:SetPoint("TOPLEFT", conn, "BOTTOMLEFT", 0, -12)
    sc:SetPoint("RIGHT", 0, 0)
    sc:SetHeight(80)
    local x = 0
    for _, item in ipairs(SHORTCUTS) do
        local b = UI:Button(sc.body, item.label, 100, "quiet", function() O.Window:Open(item.room, item.entry) end)
        UI:FitButton(b, 90)
        b:SetPoint("TOPLEFT", x, 0)
        x = x + b:GetWidth() + 6
    end

    -- Recent ----------------------------------------------------------------
    local recent = UI:Card(s, "Recent commands")
    recent:SetPoint("TOPLEFT", sc, "BOTTOMLEFT", 0, -12)
    recent:SetPoint("BOTTOMRIGHT", 0, 0)
    s.recentLines = {}
    for i = 1, 12 do
        local fs = UI:Text(recent.body, 11, "mono", C.paperInk)
        fs:SetPoint("TOPLEFT", 0, -(i - 1) * 16)
        fs:SetPoint("RIGHT", 0, 0)
        s.recentLines[i] = fs
    end

    function s:Paint()
        local line, kind = O.Transport:Describe()
        local col = kind == "ok" and C.inkOk or (kind == "info" and C.inkInfo or C.inkWarn)
        self.connText:SetText(O:ColorCode(col) .. line .. "|r")
        if O.Transport.mode == "chat" then
            self.connHelp:SetText("Commands still work. Their output is matched by timing, so it can mix with other system messages.")
        elseif O.Transport.mode == "addon" then
            self.connHelp:SetText("Every reply is matched to the button that sent it.")
        else
            self.connHelp:SetText("")
        end
        for _, b in ipairs(self.toggles) do
            local v = O.State:Get(O.State.TOGGLES[b.actionId])
            b:SetSelected(v == true)
            b:SetAlpha(v == nil and 0.7 or 1)
        end
        local entries = O.Log:Entries(#self.recentLines)
        for i, fs in ipairs(self.recentLines) do
            local req = entries[i]
            if req then
                local ink, word = UI:StatusInk(req.status)
                fs:SetText(UI:ForPaper(string.format("%s%s|r  %s  .%s", O:ColorCode(ink), word, req.time or "", req.cmd)))
            else
                fs:SetText(i == 1 and "Nothing yet. Every command ForeverGMPanel runs shows here and in the Console." or "")
            end
        end
    end

    s.OnOpen = s.Paint
    local function repaint() if s:IsVisible() then s:Paint() end end
    O:Listen("TRANSPORT_CHANGED", repaint)
    O:Listen("STATE_CHANGED", repaint)
    O:Listen("LOG_CHANGED", repaint)
    return s
end })
