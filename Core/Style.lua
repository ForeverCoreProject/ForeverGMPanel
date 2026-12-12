----------------------------------------------------------------------
-- Overseer - the look: art laid out as nine-slice boxes, three-slice bars and single textures, tinted with
-- SetVertexColor. Adapted from GuildOS's Core/Style.lua (MIT, (c) 2026 danielcosta42; see LICENSE), with its
-- skins removed: Overseer draws the Salão only.
----------------------------------------------------------------------
local O = Overseer
local Style = {}
O.Style = Style

local DIR = O.MEDIA .. "Art\\"
Style.ART = {}
for _, name in ipairs({ "wood", "grain", "glow", "titlebar", "card", "card-line", "shadow", "button", "button-soft",
                        "button-line", "pill", "pill-line", "orb", "disc", "circle", "ring", "halo", "icon-search",
                        "icon-gear", "minimap-ring" }) do
    Style.ART[name] = DIR .. name
end

-- Corners as a share of the file's side (9-slice) and caps (3-slice), as the art was drawn.
local CORNER = { card = 0.25, ["card-line"] = 0.25, shadow = 0.375 }
local CAP = { button = 0.125, ["button-soft"] = 0.125, ["button-line"] = 0.125, pill = 0.25, ["pill-line"] = 0.25 }
local CAP_RATIO = { button = 0.25, ["button-soft"] = 0.25, ["button-line"] = 0.25, pill = 0.5, ["pill-line"] = 0.5 }

local function tint(t, c, a)
    if c then t:SetVertexColor(c.r, c.g, c.b, a or c.a or 1) end
end

function Style:Texture(frame, name, layer, sub, tile)
    local t = frame:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
    if tile then
        t:SetTexture(self.ART[name], "REPEAT", "REPEAT")
        if t.SetHorizTile then t:SetHorizTile(true) end
        if t.SetVertTile then t:SetVertTile(true) end
    else
        t:SetTexture(self.ART[name])
    end
    return t
end

local NINE = { "TL", "T", "TR", "L", "C", "R", "BL", "B", "BR" }

-- A box in nine pieces: corners of `size` px, edges stretched. `inset` = { l, t, r, b }. `open = "bottom"`
-- drops the bottom row (a door). Returns box with SetColor(c, a), SetRGBA, SetShown.
function Style:Nine(frame, name, size, layer, sub, inset, open)
    local q = CORNER[name] or 0.25
    local l, tp, r, b = 0, 0, 0, 0
    if inset then l, tp, r, b = inset[1] or 0, inset[2] or 0, inset[3] or 0, inset[4] or 0 end
    local p = {}
    for _, k in ipairs(NINE) do p[k] = self:Texture(frame, name, layer, sub) end
    p.TL:SetSize(size, size); p.TL:SetPoint("TOPLEFT", frame, "TOPLEFT", l, -tp); p.TL:SetTexCoord(0, q, 0, q)
    p.TR:SetSize(size, size); p.TR:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -r, -tp); p.TR:SetTexCoord(1 - q, 1, 0, q)
    p.T:SetPoint("TOPLEFT", p.TL, "TOPRIGHT"); p.T:SetPoint("BOTTOMRIGHT", p.TR, "BOTTOMLEFT"); p.T:SetTexCoord(q, 1 - q, 0, q)
    if open == "bottom" then
        for _, k in ipairs({ "BL", "B", "BR" }) do p[k]:Hide(); p[k].__off = true end
        p.L:SetPoint("TOPLEFT", p.TL, "BOTTOMLEFT"); p.L:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", l, b); p.L:SetWidth(size)
        p.R:SetPoint("TOPRIGHT", p.TR, "BOTTOMRIGHT"); p.R:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -r, b); p.R:SetWidth(size)
        p.L:SetTexCoord(0, q, q, 1 - q); p.R:SetTexCoord(1 - q, 1, q, 1 - q)
        p.C:SetPoint("TOPLEFT", p.TL, "BOTTOMRIGHT"); p.C:SetPoint("BOTTOMRIGHT", p.R, "BOTTOMLEFT"); p.C:SetTexCoord(q, 1 - q, q, 1 - q)
    else
        p.BL:SetSize(size, size); p.BL:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", l, b); p.BL:SetTexCoord(0, q, 1 - q, 1)
        p.BR:SetSize(size, size); p.BR:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -r, b); p.BR:SetTexCoord(1 - q, 1, 1 - q, 1)
        p.B:SetPoint("TOPLEFT", p.BL, "TOPRIGHT"); p.B:SetPoint("BOTTOMRIGHT", p.BR, "BOTTOMLEFT"); p.B:SetTexCoord(q, 1 - q, 1 - q, 1)
        p.L:SetPoint("TOPLEFT", p.TL, "BOTTOMLEFT"); p.L:SetPoint("BOTTOMRIGHT", p.BL, "TOPRIGHT"); p.L:SetTexCoord(0, q, q, 1 - q)
        p.R:SetPoint("TOPLEFT", p.TR, "BOTTOMLEFT"); p.R:SetPoint("BOTTOMRIGHT", p.BR, "TOPRIGHT"); p.R:SetTexCoord(1 - q, 1, q, 1 - q)
        p.C:SetPoint("TOPLEFT", p.TL, "BOTTOMRIGHT"); p.C:SetPoint("BOTTOMRIGHT", p.BR, "TOPLEFT"); p.C:SetTexCoord(q, 1 - q, q, 1 - q)
    end
    local box = { pieces = p }
    function box:SetColor(c, a) for _, t in pairs(p) do tint(t, c, a) end end
    function box:SetRGBA(rr, gg, bb, aa) for _, t in pairs(p) do t:SetVertexColor(rr, gg, bb, aa or 1) end end
    function box:SetShown(v) for _, t in pairs(p) do t:SetShown(v and not t.__off) end end
    return box
end

-- A bar in three pieces: caps keep the art's proportions at the frame's height.
function Style:Three(frame, name, layer, sub)
    local q, ratio = CAP[name] or 0.25, CAP_RATIO[name] or 0.5
    local p = { L = self:Texture(frame, name, layer, sub), M = self:Texture(frame, name, layer, sub),
                R = self:Texture(frame, name, layer, sub) }
    p.L:SetTexCoord(0, q, 0, 1); p.M:SetTexCoord(q, 1 - q, 0, 1); p.R:SetTexCoord(1 - q, 1, 0, 1)
    p.L:SetPoint("TOPLEFT"); p.L:SetPoint("BOTTOMLEFT")
    p.R:SetPoint("TOPRIGHT"); p.R:SetPoint("BOTTOMRIGHT")
    p.M:SetPoint("TOPLEFT", p.L, "TOPRIGHT"); p.M:SetPoint("BOTTOMRIGHT", p.R, "BOTTOMLEFT")
    local function layout()
        local h, w = frame:GetHeight() or 0, frame:GetWidth() or 0
        local cap = math.max(1, h * ratio)
        if w > 0 and 2 * cap > w then cap = math.max(1, w / 2) end
        p.L:SetWidth(cap); p.R:SetWidth(cap)
    end
    layout()
    frame:HookScript("OnSizeChanged", layout)
    local bar = { pieces = p }
    function bar:SetColor(c, a) for _, t in pairs(p) do tint(t, c, a) end end
    function bar:SetRGBA(rr, gg, bb, aa) for _, t in pairs(p) do t:SetVertexColor(rr, gg, bb, aa or 1) end end
    function bar:SetShown(v) for _, t in pairs(p) do t:SetShown(v) end end
    return bar
end

----------------------------------------------------------------------
-- Painting by role:
--   window  the frame: a dark edge, the metal, the fill and a bright inner line
--   panel   a dark card on the wood
--   well    an inset on the wood (a field, a list)
--   paper   a parchment card with its grain and a soft shadow
-- Returns fill, line so a caller can recolor them.
----------------------------------------------------------------------
function Style:Paint(frame, role)
    local C = O.Colors
    if role == "window" then
        local edge = self:Nine(frame, "card-line", 8, "BACKGROUND", -8, { -1, -1, -1, -1 })
        edge:SetRGBA(0, 0, 0, 1)
        local metal = self:Nine(frame, "card", 8, "BACKGROUND", -7)
        metal:SetColor(C.lineHi)
        local fill = self:Nine(frame, "card", 6, "BACKGROUND", -6, { 3, 3, 3, 3 })
        fill:SetColor(C.bg)
        local line = self:Nine(frame, "card-line", 6, "BACKGROUND", -5, { 3, 3, 3, 3 })
        line:SetColor(C.metal2)
        return fill, line
    elseif role == "paper" then
        local soft = self:Nine(frame, "shadow", 18, "BACKGROUND", -8, { -10, -6, -10, -16 })
        soft:SetRGBA(0, 0, 0, 0.35)
        local edge = self:Nine(frame, "card", 6, "BACKGROUND", -7, { 0, 3, 0, -3 })
        edge:SetColor(C.paperEdge)
        local fill = self:Nine(frame, "card", 6, "BACKGROUND", -6)
        fill:SetColor(C.paper)
        local grain = self:Texture(frame, "grain", "BACKGROUND", -5, true)
        grain:SetPoint("TOPLEFT", 2, -2)
        grain:SetPoint("BOTTOMRIGHT", -2, 2)
        return fill, nil
    elseif role == "well" then
        local fill = self:Nine(frame, "card", 5, "BACKGROUND", -6)
        fill:SetColor(C.well, 0.85)
        local line = self:Nine(frame, "card-line", 5, "BACKGROUND", -5)
        line:SetColor(C.line)
        return fill, line
    end
    local fill = self:Nine(frame, "card", 8, "BACKGROUND", -6)
    fill:SetColor(C.darkCard)
    local line = self:Nine(frame, "card-line", 8, "BACKGROUND", -5)
    line:SetColor(C.lineHi)
    return fill, line
end

-- The wood behind the content: tiled boards and the fire's glow in the bottom-right corner.
function Style:PaintWood(frame, area)
    area = area or frame
    local wood = self:Texture(frame, "wood", "BACKGROUND", 0, true)
    wood:SetAllPoints(area)
    local glow = self:Texture(frame, "glow", "BACKGROUND", 2)
    glow:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT")
    local function size()
        local w, h = area:GetWidth() or 0, area:GetHeight() or 0
        glow:SetSize(math.max(1, math.min(w, 760) * 0.9), math.max(1, math.min(h, 560) * 0.9))
    end
    size()
    area:HookScript("OnSizeChanged", size)
    return wood, glow
end
