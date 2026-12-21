----------------------------------------------------------------------
-- ForeverGMPanel - the minimap button: left-click opens the window, right-click shows or hides the GM bar,
-- drag moves it around the minimap's edge.
----------------------------------------------------------------------
local O = ForeverGMPanel
local UI = O.UI
local C = O.Colors
local Style = O.Style

local M = O:Module("Minimap")
local b

local function place()
    local angle = math.rad(O.db.minimap.angle or 200)
    local r = (Minimap:GetWidth() / 2) + 6
    b:ClearAllPoints()
    b:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

local function build()
    b = CreateFrame("Button", "ForeverGMPanelMinimapButton", Minimap)
    b:SetSize(30, 30)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    local orb = Style:Texture(b, "orb", "ARTWORK", 0)
    orb:SetPoint("CENTER"); orb:SetSize(24, 24)
    orb:SetVertexColor(C.crest.r, C.crest.g, C.crest.b, 1)
    local ring = Style:Texture(b, "minimap-ring", "OVERLAY", 0)
    ring:SetAllPoints()
    ring:SetVertexColor(C.metal2.r, C.metal2.g, C.metal2.b, 1)
    local letter = UI:Text(b, 13, "windowTitle", C.crestInk)
    letter:SetPoint("CENTER", 0, 0)
    letter:SetText("O")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnClick", function(_, btn)
        if btn == "RightButton" then O.Bar:Toggle() else O.Window:Toggle() end
    end)
    b:SetScript("OnDragStart", function(self)
        self:SetScript("OnUpdate", function()
            local mx, my = Minimap:GetCenter()
            local cx, cy = GetCursorPosition()
            local s = Minimap:GetEffectiveScale()
            O.db.minimap.angle = math.deg(math.atan2(cy / s - my, cx / s - mx))
            place()
        end)
    end)
    b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    b:SetScript("OnEnter", function(self)
        ring:SetVertexColor(C.gold.r, C.gold.g, C.gold.b, 1)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("ForeverGMPanel", 1, 0.82, 0)
        GameTooltip:AddLine((O.Transport:Describe()), 1, 1, 1, true)
        GameTooltip:AddLine("Click: open  \194\183  Right-click: GM bar  \194\183  Drag: move", 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function()
        ring:SetVertexColor(C.metal2.r, C.metal2.g, C.metal2.b, 1)
        GameTooltip:Hide()
    end)
    place()
end

function M:SetShown(on)
    O.db.minimap.hide = not on
    if on then
        if not b then build() end
        b:Show()
    elseif b then
        b:Hide()
    end
end

function M:Init()
    if not O.db.minimap.hide then self:SetShown(true) end
end
