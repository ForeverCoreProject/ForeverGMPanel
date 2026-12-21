----------------------------------------------------------------------
-- ForeverGMPanel - the main window.
--   title bar   the crest, "ForeverGMPanel" and the connection line; the rooms as doors standing on its bottom
--               line; round tools on the right (search, settings, close)
--   side list   the open room's entries (hidden when a room has only one)
--   content     the entry's screen, on the wood
--   footer      the last command and how it ended
-- The layout is adapted from third-party MIT code; see NOTICE.md.
----------------------------------------------------------------------
local O = ForeverGMPanel
local UI = O.UI
local C = O.Colors
local Style = O.Style

local W = O:Module("Window")

local DEFAULT_W, DEFAULT_H = 960, 620
local MIN_W, MIN_H = 680, 440
local EDGE, TITLE_H, DOOR_H, SIDE_W, FOOT_H = 3, 50, 32, 176, 24
local CREST = 34

local f   -- the frame, built on first open

local function text(parent, size, role, color)
    return UI:Text(parent, size, role, color)
end

----------------------------------------------------------------------
-- Geometry
----------------------------------------------------------------------
local function save()
    if not f then return end
    local g = O.db.window
    g.left, g.top = f:GetLeft(), f:GetTop()
    g.width, g.height = f:GetWidth(), f:GetHeight()
end

local function restore()
    local g = O.db.window
    f:SetSize(g.width or DEFAULT_W, g.height or DEFAULT_H)
    f:ClearAllPoints()
    if g.left and g.top then
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", g.left, g.top)
    else
        f:SetPoint("CENTER")
    end
end

function W:ResetPosition()
    O.db.window = {}
    if f then restore() end
end

----------------------------------------------------------------------
-- Building
----------------------------------------------------------------------
local function build()
    f = CreateFrame("Frame", "ForeverGMPanelWindow", UIParent)
    f:SetFrameStrata("HIGH")
    f:SetMovable(true)
    f:SetResizable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    if f.SetResizeBounds then f:SetResizeBounds(MIN_W, MIN_H) elseif f.SetMinResize then f:SetMinResize(MIN_W, MIN_H) end
    f:Hide()
    tinsert(UISpecialFrames, "ForeverGMPanelWindow")   -- Escape closes it
    Style:Paint(f, "window")
    restore()
    f:SetScale(O:Setting("scale") or 1)
    f.screens, f.doors, f.sideButtons = {}, {}, {}

    -- Title bar ---------------------------------------------------------
    local bar = CreateFrame("Frame", nil, f)
    bar:SetPoint("TOPLEFT", EDGE, -EDGE)
    bar:SetPoint("TOPRIGHT", -EDGE, -EDGE)
    bar:SetHeight(TITLE_H)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() f:StartMoving() end)
    bar:SetScript("OnDragStop", function() f:StopMovingOrSizing(); save() end)
    bar:SetScript("OnMouseDown", function(_, btn) if btn == "LeftButton" then f:Raise() end end)
    local tb = Style:Texture(bar, "titlebar", "BACKGROUND")
    tb:SetAllPoints()
    local barLine = UI:Line(bar, C.lineHi)
    barLine:SetHeight(2)
    barLine:SetPoint("BOTTOMLEFT"); barLine:SetPoint("BOTTOMRIGHT")
    f.bar = bar

    local crest = CreateFrame("Frame", nil, bar)
    crest:SetSize(CREST, CREST)
    crest:SetPoint("LEFT", 10, 0)
    local orb = Style:Texture(crest, "orb", "ARTWORK", 0); orb:SetAllPoints()
    orb:SetVertexColor(C.crest.r, C.crest.g, C.crest.b, 1)
    local ring = Style:Texture(crest, "ring", "ARTWORK", 4); ring:SetAllPoints()
    ring:SetVertexColor(C.metal2.r, C.metal2.g, C.metal2.b, 1)
    local letter = text(crest, 17, "windowTitle", C.crestInk)
    letter:SetPoint("CENTER", 0, 0)
    letter:SetText("O")

    local name = text(bar, nil, "windowTitle", C.gold)
    name:SetPoint("TOPLEFT", crest, "TOPRIGHT", 8, -2)
    name:SetText("ForeverGMPanel")
    f.meta = text(bar, 11, "caption", C.textSoft)
    f.meta:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -2)
    f.meta:SetWidth(170)

    local close = UI:RoundTool(bar, "x", 24, nil, function() f:Hide() end)
    close.bg:SetVertexColor(C.close.r, C.close.g, C.close.b, 1)
    close.ring:SetVertexColor(C.closeLine.r, C.closeLine.g, C.closeLine.b, 1)
    close:SetScript("OnLeave", function() close.ring:SetVertexColor(C.closeLine.r, C.closeLine.g, C.closeLine.b, 1) end)
    close:SetPoint("RIGHT", -10, 0)
    local gear = UI:RoundTool(bar, "icon-gear", 28, "Settings", function() W:Open("settings") end)
    gear:SetPoint("RIGHT", close, "LEFT", -6, 0)
    local search = UI:RoundTool(bar, "icon-search", 28, "Search actions (Ctrl-F)", function() W:OpenSearch() end)
    search:SetPoint("RIGHT", gear, "LEFT", -6, 0)

    -- Doors: one per room, standing on the bar's bottom line.
    local doorsLeft = 10 + CREST + 8 + 176
    local x = doorsLeft
    for _, room in ipairs(UI.ROOMS) do
        if not room.hidden then
            local d = CreateFrame("Button", nil, bar)
            d:SetHeight(DOOR_H)
            d.room = room.id
            d.fill = Style:Nine(d, "card", 6, "BACKGROUND", 1, nil, "bottom"); d.fill:SetColor(C.wood)
            d.edge = Style:Nine(d, "card-line", 6, "BACKGROUND", 2, nil, "bottom"); d.edge:SetColor(C.lineHi)
            d.label = text(d, 13, "body", C.door)
            d.label:SetPoint("CENTER", 0, -1)
            d.label:SetText(room.label)
            d:SetWidth(math.ceil(d.label:GetStringWidth()) + 22)
            d:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", x, 0)
            x = x + d:GetWidth() + 1
            function d:Paint(hover)
                local active = f.room == self.room
                self.fill:SetShown(active); self.edge:SetShown(active)
                O:ApplyFont(self.label, 13, active and "button" or "body")
                local ink = active and C.gold or (hover and C.text or C.door)
                self.label:SetTextColor(ink.r, ink.g, ink.b)
            end
            d:SetScript("OnEnter", function(self) self:Paint(true) end)
            d:SetScript("OnLeave", function(self) self:Paint(false) end)
            d:SetScript("OnClick", function(self) W:Open(self.room) end)
            f.doors[#f.doors + 1] = d
        end
    end
    -- The window can't be narrower than its doors and tools.
    local needW = x + 3 * 34 + 20
    if f.SetResizeBounds then f:SetResizeBounds(math.max(MIN_W, needW), MIN_H) end
    if f:GetWidth() < needW then f:SetWidth(needW) end

    -- Side list ----------------------------------------------------------
    local side = UI:Panel(f, "panel")
    side:SetPoint("TOPLEFT", EDGE + 8, -(EDGE + TITLE_H + 8))
    side:SetPoint("BOTTOMLEFT", EDGE + 8, EDGE + FOOT_H + 8)
    side:SetWidth(SIDE_W)
    f.side = side
    f.sideTitle = text(side, nil, "sectionTitle", C.gold2)
    f.sideTitle:SetPoint("TOPLEFT", 12, -12)

    -- Content -------------------------------------------------------------
    local area = CreateFrame("Frame", nil, f)
    area:SetPoint("TOPLEFT", EDGE, -(EDGE + TITLE_H))
    area:SetPoint("BOTTOMRIGHT", -EDGE, EDGE + FOOT_H)
    Style:PaintWood(f, area)
    local content = CreateFrame("Frame", nil, f)
    f.content = content

    -- Footer -------------------------------------------------------------
    local foot = CreateFrame("Frame", nil, f)
    foot:SetPoint("BOTTOMLEFT", EDGE, EDGE)
    foot:SetPoint("BOTTOMRIGHT", -EDGE, EDGE)
    foot:SetHeight(FOOT_H)
    local fbg = foot:CreateTexture(nil, "BACKGROUND")
    fbg:SetTexture("Interface\\Buttons\\WHITE8x8"); fbg:SetAllPoints()
    fbg:SetVertexColor(C.popup.r, C.popup.g, C.popup.b, 1)
    local fline = UI:Line(foot, C.lineHi); fline:SetPoint("TOPLEFT"); fline:SetPoint("TOPRIGHT")
    f.footText = text(foot, 11, "mono", C.label)
    f.footText:SetPoint("LEFT", 12, 0)
    f.footText:SetPoint("RIGHT", -40, 0)
    f.footText:SetText("Ready.")

    -- Resize grip -------------------------------------------------------
    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", -4, 4)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
    grip:SetScript("OnMouseUp", function() f:StopMovingOrSizing(); save() end)

    -- Ctrl-F opens the search while the window has the keyboard.
    f:SetScript("OnKeyDown", function(self, key)
        if key == "F" and IsControlKeyDown() then
            self:SetPropagateKeyboardInput(false)
            W:OpenSearch()
        else
            self:SetPropagateKeyboardInput(true)
        end
    end)
    if f.SetPropagateKeyboardInput then f:EnableKeyboard(true) else f:EnableKeyboard(false) end
end

----------------------------------------------------------------------
-- The title bar's connection line and the footer
----------------------------------------------------------------------
local function paintMeta()
    if not f then return end
    local line, kind = O.Transport:Describe()
    local short = ({ ok = "Connected", warn = O.Transport.mode == "chat" and "Chat commands" or "Not connected", info = "Connecting..." })[kind]
    local col = kind == "ok" and C.ok or (kind == "info" and C.info or C.warn)
    local gm = O.State:Get("gm")
    local gmText = gm == true and "  \194\183  GM on" or (gm == false and "  \194\183  GM off" or "")
    f.meta:SetText(O:ColorCode(col) .. (short or line) .. "|r" .. gmText)
end

local function paintFoot(req)
    if not f or not req then return end
    local col = UI:StatusColor(req.status)
    local _, word = UI:StatusInk(req.status)
    local first = req.lines[1] and ("  \226\128\148  " .. req.lines[1]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|[rhH][^|]*", "")) or ""
    f.footText:SetText(O:ColorCode(col) .. word .. "|r  ." .. req.cmd .. first)
end

----------------------------------------------------------------------
-- Rooms and entries
----------------------------------------------------------------------
local function layoutContent(showSide)
    f.content:ClearAllPoints()
    if showSide then
        f.content:SetPoint("TOPLEFT", f.side, "TOPRIGHT", 12, 0)
    else
        f.content:SetPoint("TOPLEFT", EDGE + 12, -(EDGE + TITLE_H + 8))
    end
    f.content:SetPoint("BOTTOMRIGHT", -(EDGE + 10), EDGE + FOOT_H + 8)
end

local function sideButton(i)
    local b = f.sideButtons[i]
    if b then return b end
    b = UI:Button(f.side, "", SIDE_W - 20, "darkpill")
    b.label:SetJustifyH("LEFT")
    b.label:SetPoint("LEFT", 12, 0)
    f.sideButtons[i] = b
    return b
end

local function screenFor(room, entry)
    local key = room.id .. "/" .. entry.id
    local s = f.screens[key]
    if s then return s end
    if entry.screen then
        local def = UI.screens[entry.screen]
        s = def and def.Build(f.content) or CreateFrame("Frame", nil, f.content)
    else
        s = UI:ActionList(f.content, { subject = entry.subject })
        s.isActions = true
        s:SetActions(O.Catalog:For(room.id, entry.id), "Nothing here yet.")
    end
    s:SetAllPoints(f.content)
    s:Hide()
    f.screens[key] = s
    return s
end

-- Open room `roomId` on entry `entryId` (else the one last used, else its first). Returns the screen.
function W:Open(roomId, entryId, ...)
    if not f then build() end
    local room = UI:Room(roomId) or UI.ROOMS[1]
    entryId = entryId or O.db.rooms[room.id]
    local entry = UI:Entry(room.id, entryId)
    f.room, f.entry = room.id, entry.id
    O.db.rooms[room.id] = entry.id
    for _, d in ipairs(f.doors) do d:Paint(false) end

    local many = #room.entries > 1
    f.side:SetShown(many)
    layoutContent(many)
    if many then
        f.sideTitle:SetText(room.label)
        for i, e in ipairs(room.entries) do
            local b = sideButton(i)
            b:SetLabel(e.label .. (e.badge and e.badge() or ""))
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", 10, -38 - (i - 1) * (UI.FIELD + 4))
            b:SetSelected(e.id == entry.id)
            b:SetScript("OnClick", function() W:Open(room.id, e.id) end)
            b:Show()
        end
        for i = #room.entries + 1, #f.sideButtons do f.sideButtons[i]:Hide() end
    end

    for _, s in pairs(f.screens) do s:Hide() end
    local screen = screenFor(room, entry)
    screen:Show()
    if screen.OnOpen then screen:OnOpen(entry, ...) end
    if screen.isActions and screen.who then screen:UseTarget(false) end
    f:Show()
    f:Raise()
    paintMeta()
    return screen
end

function W:Toggle()
    if f and f:IsShown() then f:Hide() else self:Open(f and f.room or "desk", f and f.entry) end
end

function W:IsShown() return f and f:IsShown() end

-- The player card for `name` (or your target), with their info fetched.
function W:OpenPlayer(name)
    local screen = self:Open("players", "card")
    if name then screen:SetSubject(name) else screen:UseTarget(true) end
    local card = screen.cards["pl.pinfo"]
    if card and screen.who:GetText() ~= "" then screen:Run(card) end
end

function W:OpenSearch(query)
    local screen = self:Open("search", "search")
    if screen.Focus then screen:Focus(query) end
end

function W:Init()
    O:Listen("TRANSPORT_CHANGED", paintMeta)
    O:Listen("STATE_CHANGED", paintMeta)
    O:Listen("LOG_CHANGED", function(req) paintFoot(req) end)
    O:Listen("REQUEST_OUTPUT", function(req) paintFoot(req) end)
    -- Entries with a count (Tickets) repaint their label when it changes.
    O:Listen("TICKETS_CHANGED", function()
        if not (f and f:IsShown()) then return end
        local room = UI:Room(f.room)
        for i, e in ipairs(room and room.entries or {}) do
            if e.badge and f.sideButtons[i] then f.sideButtons[i]:SetLabel(e.label .. e.badge()) end
        end
    end)
    O:Listen("SETTINGS_CHANGED", function(key, value)
        if key == "scale" and f then f:SetScale(value or 1) end
    end)
end
