----------------------------------------------------------------------
-- ForeverGMPanel - the GM bar: a small draggable strip for use while playing.
--   [O]  GM  Vis  Fly  God  |  Speed 1 3 10  |  Who?  Gift
-- Toggles light up when on; dim while unknown. Who? opens the player card for your target, Gift the gift
-- screen. Drag the bar by any part of it; right-click the crest to hide it (/fgm bar brings it back).
----------------------------------------------------------------------
local O = ForeverGMPanel
local UI = O.UI
local C = O.Colors
local Style = O.Style

local Bar = O:Module("Bar")
local f

local TOGGLES = {
    { id = "me.gm", label = "GM", tip = "GM mode" },
    { id = "me.visible", label = "Vis", tip = "Visible to players" },
    { id = "me.fly", label = "Fly", tip = "Fly" },
    { id = "me.god", label = "God", tip = "God mode" },
}

local function build()
    f = CreateFrame("Frame", "ForeverGMPanelBar", UIParent)
    f:SetSize(10, 34)
    f:SetFrameStrata("MEDIUM")
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    -- ForeverGMPanel saves the position itself; the client's own layout cache would fight it.
    if f.SetDontSavePosition then f:SetDontSavePosition(true) end
    Style:Paint(f, "window")

    -- Drag the bar by any part of it: its background, the crest, or any button (a click without movement
    -- is still a click).
    local function startMove() f:StartMoving() end
    local function stopMove()
        f:StopMovingOrSizing()
        local p = O.db.bar
        p.left, p.top = f:GetLeft(), f:GetTop()
    end
    local function draggable(frame)
        frame:RegisterForDrag("LeftButton")
        frame:SetScript("OnDragStart", startMove)
        frame:SetScript("OnDragStop", stopMove)
    end
    draggable(f)

    local crest = CreateFrame("Button", nil, f)
    crest:SetSize(26, 26)
    crest:SetPoint("LEFT", 6, 0)
    local orb = Style:Texture(crest, "orb", "ARTWORK", 0); orb:SetAllPoints()
    orb:SetVertexColor(C.crest.r, C.crest.g, C.crest.b, 1)
    local ring = Style:Texture(crest, "ring", "ARTWORK", 2); ring:SetAllPoints()
    ring:SetVertexColor(C.metal2.r, C.metal2.g, C.metal2.b, 1)
    local letter = UI:Text(crest, 13, "windowTitle", C.crestInk)
    letter:SetPoint("CENTER")
    letter:SetText("O")
    crest:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    draggable(crest)
    crest:SetScript("OnClick", function(_, btn)
        if btn == "RightButton" then Bar:SetShown(false) else O.Window:Toggle() end
    end)
    UI:Tooltip(crest, "ForeverGMPanel", { "Click: open the window", "Drag anywhere on the bar: move it", "Right-click: hide the bar (/fgm bar)" })

    local x = 38
    local function add(b, gap)
        draggable(b)
        b:SetPoint("LEFT", x, 0)
        x = x + b:GetWidth() + (gap or 3)
        return b
    end
    local function sep()
        local t = UI:Line(f, C.lineHi)
        t:SetSize(1, 20)
        t:SetPoint("LEFT", x + 3, 0)
        x = x + 9
    end

    f.toggles = {}
    for _, t in ipairs(TOGGLES) do
        local b = UI:Button(f, t.label, 40, "darkpill", function() O.State:Flip(t.id) end)
        b:SetHeight(22)
        b.actionId = t.id
        UI:Tooltip(b, t.tip, function()
            local v = O.State:Get(O.State.TOGGLES[t.id])
            return { v == nil and "Not set since login. Click to turn on." or (v and "On. Click to turn off." or "Off. Click to turn on.") }
        end)
        add(b)
        f.toggles[#f.toggles + 1] = b
    end
    sep()
    local lab = UI:Text(f, 11, "caption", C.label)
    lab:SetText("Speed")
    lab:SetPoint("LEFT", x, 0)
    x = x + math.ceil(lab:GetStringWidth()) + 5
    for _, n in ipairs({ 1, 3, 10 }) do
        local b = UI:Button(f, tostring(n), 26, "darkpill", function()
            O.Transport:Run("modify speed all " .. n, nil, { source = "bar", label = "Speed " .. n })
        end)
        b:SetHeight(22)
        UI:Tooltip(b, "Speed " .. n, { "Your target's, or yours with nothing targeted." })
        add(b)
    end
    sep()
    local who = UI:Button(f, "Who?", 46, "darkpill", function() O.Window:OpenPlayer() end)
    who:SetHeight(22)
    UI:Tooltip(who, "Player card", { "Opens your target's player card and fetches their info." })
    add(who)
    local gift = UI:Button(f, "Gift", 42, "darkpill", function() O.Window:Open("items", "gift") end)
    gift:SetHeight(22)
    add(gift)
    f.tickets = UI:Button(f, "Tickets", 78, "darkpill", function() O.Window:Open("desk", "tickets") end)
    f.tickets:SetHeight(22)
    UI:Tooltip(f.tickets, "Tickets", function()
        local n, unread, mine = O.Tickets:Count()
        return { string.format("%d open, %d unread, %d assigned to you", n, unread, mine) }
    end)
    add(f.tickets)
    f:SetWidth(x + 6)

    local p = O.db.bar
    f:ClearAllPoints()
    if p.left and p.top then
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p.left, p.top)
    else
        f:SetPoint("TOP", UIParent, "TOP", 0, -120)
    end
end

function Bar:Paint()
    if not f then return end
    local n, unread = O.Tickets:Count()
    f.tickets:SetLabel(n > 0 and string.format("Tickets %d", n) or "Tickets")
    f.tickets:SetSelected(unread > 0)
    for _, b in ipairs(f.toggles) do
        local v = O.State:Get(O.State.TOGGLES[b.actionId])
        b:SetSelected(v == true)
        b:SetAlpha(v == nil and 0.65 or 1)
    end
end

function Bar:SetShown(on)
    O.db.bar.shown = on and true or false
    if on then
        if not f then build() end
        f:Show()
        self:Paint()
    elseif f then
        f:Hide()
    end
end

function Bar:Toggle() self:SetShown(not (f and f:IsShown())) end

function Bar:Init()
    O:Listen("STATE_CHANGED", function() Bar:Paint() end)
    O:Listen("TICKETS_CHANGED", function() Bar:Paint() end)
    if O.db.bar.shown then self:SetShown(true) end
end
