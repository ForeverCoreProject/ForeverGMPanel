----------------------------------------------------------------------
-- ForeverGMPanel - the widget kit: text, buttons, fields, cards, lists, segmented choices, the confirm dialog.
-- Everything draws with Core/Style.lua's art in the Salão palette.
----------------------------------------------------------------------
local O = ForeverGMPanel
local C = O.Colors
local Style = O.Style
local UI = {}
O.UI = UI

UI.PAD   = 12
UI.FIELD = 26   -- a field's and a button's height
UI.GAP   = 8

----------------------------------------------------------------------
-- Text
----------------------------------------------------------------------
function UI:Text(parent, size, role, color, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    O:ApplyFont(fs, size, role)
    fs:SetShadowOffset(0, 0)
    color = color or C.text
    fs:SetTextColor(color.r, color.g, color.b, color.a or 1)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

function UI:Tooltip(frame, title, lines)
    frame:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(type(title) == "function" and title() or title, 1, 0.82, 0)
        local ls = type(lines) == "function" and lines() or lines
        for _, l in ipairs(ls or {}) do GameTooltip:AddLine(l, 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    frame:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

----------------------------------------------------------------------
-- Buttons. Variants:
--   primary  crimson with gold ink (the action of a card)
--   danger   crimson, red-lit (a destructive action)
--   dark     the dark bronze button (secondary, on the wood)
--   quiet    cream on the parchment (secondary, on a card)
--   ghost    text only
--   pill     a segment of a choice; :SetSelected(v)
----------------------------------------------------------------------
local VARIANTS = {
    primary = { art = "button", fill = C.crimson, line = C.crimsonLine, ink = C.crimsonInk },
    danger  = { art = "button", fill = O.hex("7a140c"), line = C.danger, ink = O.hex("ffd9d4") },
    dark    = { art = "button", fill = C.darkButton, line = C.lineHi, ink = C.darkInk },
    quiet   = { art = "button-soft", fill = C.quiet, line = C.paperRule, ink = C.quietInk },
    ghost   = { ink = C.textSoft },
    pill    = { art = "pill", fill = C.paperShade, line = C.paperRule, ink = C.paperInk,
                selFill = C.crimson, selLine = C.crimsonLine, selInk = C.crimsonInk },
    darkpill = { art = "pill", fill = C.darkButton, line = C.lineHi, ink = C.door,
                 selFill = C.wood, selLine = C.metal2, selInk = C.gold },
}

function UI:Button(parent, label, width, variant, onClick)
    local v = VARIANTS[variant or "dark"] or VARIANTS.dark
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width or 100, UI.FIELD)
    if v.art then
        local lineArt = v.art == "pill" and "pill-line" or "button-line"
        b.fill = Style:Three(b, v.art, "BACKGROUND", 1)
        b.line = Style:Three(b, lineArt, "BACKGROUND", 2)
    end
    b.label = UI:Text(b, nil, "button", v.ink)
    b.label:SetJustifyH("CENTER")
    b.label:SetPoint("LEFT", 6, 0)
    b.label:SetPoint("RIGHT", -6, 0)
    b.label:SetText(label or "")
    b.variant = v
    local function paint(self, hover)
        local sel = self.selected
        local fill = sel and v.selFill or v.fill
        local line = sel and v.selLine or v.line
        local ink = sel and v.selInk or v.ink
        if not self:IsEnabled() then
            ink = C.disabled
        elseif hover and not sel and v.art == nil then
            ink = C.gold
        end
        if self.fill and fill then
            local k = (hover and self:IsEnabled()) and 1.18 or 1
            self.fill:SetRGBA(math.min(1, fill.r * k), math.min(1, fill.g * k), math.min(1, fill.b * k), self:IsEnabled() and 1 or 0.5)
        end
        if self.line and line then self.line:SetColor(line) end
        self.label:SetTextColor(ink.r, ink.g, ink.b)
    end
    b.Paint = paint
    function b:SetSelected(on) self.selected = on and true or false; paint(self, false) end
    function b:SetLabel(t) self.label:SetText(t) end
    b:SetScript("OnEnter", function(self) paint(self, true) end)
    b:SetScript("OnLeave", function(self) paint(self, false) end)
    b:SetScript("OnEnable", function(self) paint(self, false) end)
    b:SetScript("OnDisable", function(self) paint(self, false) end)
    if onClick then b:SetScript("OnClick", onClick) end
    paint(b, false)
    return b
end

-- A width that fits the label.
function UI:FitButton(b, min)
    b:SetWidth(math.max(min or 60, math.ceil(b.label:GetStringWidth()) + 28))
    return b
end

-- A round tool for a title bar: an icon (texture path or art name) or a glyph.
function UI:RoundTool(parent, icon, size, tip, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size or 28, size or 28)
    local bg = Style:Texture(b, "disc", "BACKGROUND", 1)
    bg:SetAllPoints()
    bg:SetVertexColor(C.popup.r, C.popup.g, C.popup.b, 1)
    local ring = Style:Texture(b, "ring", "BORDER", 1)
    ring:SetAllPoints()
    ring:SetVertexColor(C.lineHi.r, C.lineHi.g, C.lineHi.b, 1)
    if icon and (Style.ART[icon] or icon:find("\\")) then
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetTexture(Style.ART[icon] or icon)
        t:SetPoint("CENTER")
        t:SetSize((size or 28) * 0.55, (size or 28) * 0.55)
        t:SetVertexColor(C.door.r, C.door.g, C.door.b, 1)
        b.icon = t
    else
        b.glyph = UI:Text(b, 14, "button", C.door)
        b.glyph:SetPoint("CENTER", 0, 0)
        b.glyph:SetText(icon or "")
    end
    b:SetScript("OnEnter", function() ring:SetVertexColor(C.gold.r, C.gold.g, C.gold.b, 1) end)
    b:SetScript("OnLeave", function() ring:SetVertexColor(C.lineHi.r, C.lineHi.g, C.lineHi.b, 1) end)
    if tip then UI:Tooltip(b, tip) end
    if onClick then b:SetScript("OnClick", onClick) end
    b.ring, b.bg = ring, bg
    return b
end

----------------------------------------------------------------------
-- Fields
----------------------------------------------------------------------
-- A text field. opts: placeholder, numeric, paper (drawn for a parchment card), onEnter(text), onChange(text)
function UI:Input(parent, width, opts)
    opts = opts or {}
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width or 160, UI.FIELD)
    local fill = Style:Nine(holder, "card", 5, "BACKGROUND", -6)
    local line = Style:Nine(holder, "card-line", 5, "BACKGROUND", -5)
    local ink
    if opts.paper then
        fill:SetColor(C.paperLight); line:SetColor(C.paperRule); ink = C.paperInk
    else
        fill:SetColor(C.well, 0.9); line:SetColor(C.line); ink = C.text
    end
    local eb = CreateFrame("EditBox", nil, holder)
    eb:SetPoint("TOPLEFT", 8, 0)
    eb:SetPoint("BOTTOMRIGHT", -8, 0)
    eb:SetAutoFocus(false)
    eb:SetMaxLetters(opts.max or 240)
    O:ApplyFont(eb, 12, "body")
    eb:SetTextColor(ink.r, ink.g, ink.b)
    if opts.numeric then eb:SetNumeric(false) end   -- negative numbers and decimals are allowed
    local ph = UI:Text(holder, 12, "body", opts.paper and C.paperSoft or C.labelDim)
    ph:SetPoint("LEFT", 8, 0)
    ph:SetPoint("RIGHT", -8, 0)
    ph:SetText(opts.placeholder or "")
    local function placeholder() ph:SetShown(eb:GetText() == "" and not eb:HasFocus()) end
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEnterPressed", function(self)
        if opts.onEnter then opts.onEnter(self:GetText()) else self:ClearFocus() end
    end)
    eb:SetScript("OnEditFocusGained", function()
        placeholder()
        line:SetColor(C.metal2)
        UI.focused = holder
    end)
    eb:SetScript("OnEditFocusLost", function()
        placeholder()
        line:SetColor(opts.paper and C.paperRule or C.line)
        if UI.focused == holder then UI.focused = nil end
    end)
    eb:SetScript("OnTextChanged", function(self, user)
        placeholder()
        if opts.onChange and user then opts.onChange(self:GetText()) end
    end)
    holder.edit = eb
    function holder:GetText() return eb:GetText() end
    function holder:SetText(t) eb:SetText(t or ""); placeholder() end
    function holder:SetFocus() eb:SetFocus() end
    function holder:ClearFocus() eb:ClearFocus() end
    function holder:SetPlaceholder(t) ph:SetText(t or "") end
    placeholder()
    return holder
end

-- A row of pills, one per option; :GetValue(), :SetValue(v). onChange(value).
-- holder.natural is the one-row width; :Wrap(width) breaks the pills into rows no wider than `width` and
-- returns the height (a choice with many options, like the enchant slots, would otherwise run off its card).
local CHOICE_GAP, CHOICE_ROW = 4, UI.FIELD + 2
function UI:Choice(parent, options, value, onChange, dark)
    local holder = CreateFrame("Frame", nil, parent)
    holder.buttons, holder.value = {}, value
    for _, opt in ipairs(options) do
        local b = UI:Button(holder, opt.label, 60, dark and "darkpill" or "pill")
        UI:FitButton(b, 48)
        b:SetHeight(UI.FIELD - 2)
        b:SetScript("OnClick", function()
            holder:SetValue(opt.value)
            if onChange then onChange(opt.value) end
        end)
        b.value = opt.value
        holder.buttons[#holder.buttons + 1] = b
    end
    function holder:Wrap(width)
        local x, y, widest = 0, 0, 0
        for _, b in ipairs(self.buttons) do
            local w = b:GetWidth()
            if x > 0 and width and x + w > width then x, y = 0, y - CHOICE_ROW end
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", x, y - 1)
            x = x + w + CHOICE_GAP
            widest = math.max(widest, x - CHOICE_GAP)
        end
        local h = -y + UI.FIELD
        self:SetSize(math.max(1, widest), h)
        return h
    end
    holder:Wrap(nil)
    holder.natural = holder:GetWidth()
    function holder:SetValue(v)
        self.value = v
        for _, b in ipairs(self.buttons) do b:SetSelected(b.value == v) end
    end
    function holder:GetValue() return self.value end
    holder:SetValue(value)
    return holder
end

----------------------------------------------------------------------
-- Containers
----------------------------------------------------------------------
-- A parchment card with a title in Cinzel (the paper's dark red). card.body is where content goes.
function UI:Card(parent, title)
    local card = CreateFrame("Frame", nil, parent)
    Style:Paint(card, "paper")
    if title then
        card.title = UI:Text(card, nil, "sectionTitle", C.paperTitle)
        card.title:SetPoint("TOPLEFT", UI.PAD, -10)
        card.title:SetPoint("RIGHT", -UI.PAD, 0)
        card.title:SetText(title)
    end
    card.body = CreateFrame("Frame", nil, card)
    card.body:SetPoint("TOPLEFT", UI.PAD, title and -34 or -UI.PAD)
    card.body:SetPoint("BOTTOMRIGHT", -UI.PAD, UI.PAD)
    return card
end

function UI:Panel(parent, role)
    local f = CreateFrame("Frame", nil, parent)
    Style:Paint(f, role or "panel")
    return f
end

-- A vertical scroll area. Returns scroll, child: put content in child and call scroll:SetContentHeight(h).
function UI:Scroll(parent)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(1, 1)
    scroll:SetScrollChild(child)
    scroll:EnableMouseWheel(true)
    -- A thin bar on the right, drawn by hand so it matches the look.
    local track = scroll:CreateTexture(nil, "OVERLAY")
    track:SetTexture("Interface\\Buttons\\WHITE8x8")
    track:SetVertexColor(C.line.r, C.line.g, C.line.b, 0.6)
    track:SetWidth(3)
    track:SetPoint("TOPRIGHT", 0, 0)
    track:SetPoint("BOTTOMRIGHT", 0, 0)
    local thumb = scroll:CreateTexture(nil, "OVERLAY", nil, 1)
    thumb:SetTexture("Interface\\Buttons\\WHITE8x8")
    thumb:SetVertexColor(C.metal2.r, C.metal2.g, C.metal2.b, 0.9)
    thumb:SetWidth(3)
    local function update()
        local h, view = child:GetHeight(), scroll:GetHeight()
        local max = math.max(0, h - view)
        local cur = math.min(scroll:GetVerticalScroll(), max)
        if cur ~= scroll:GetVerticalScroll() then scroll:SetVerticalScroll(cur) end
        local show = max > 1
        track:SetShown(show); thumb:SetShown(show)
        if show then
            local th = math.max(20, view * view / h)
            thumb:SetHeight(th)
            thumb:ClearAllPoints()
            thumb:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, -(view - th) * (cur / max))
        end
    end
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local max = math.max(0, child:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 48)))
        update()
    end)
    scroll:SetScript("OnSizeChanged", function(self, w)
        child:SetWidth(math.max(1, (w or self:GetWidth()) - 8))
        update()
    end)
    function scroll:SetContentHeight(h)
        child:SetHeight(math.max(1, h))
        update()
    end
    function scroll:ScrollToTop() self:SetVerticalScroll(0); update() end
    function scroll:ContentWidth() return math.max(1, self:GetWidth() - 8) end
    return scroll, child
end

-- A hairline.
function UI:Line(parent, color, layer)
    local t = parent:CreateTexture(nil, layer or "BORDER")
    t:SetTexture("Interface\\Buttons\\WHITE8x8")
    local c = color or C.line
    t:SetVertexColor(c.r, c.g, c.b, c.a or 1)
    t:SetHeight(1)
    return t
end

-- A status color on the paper for a request status.
----------------------------------------------------------------------
-- Server text on parchment. The server colors its own lines (|cAARRGGBB ... |r) for the dark chat frame:
-- white names, pale links. On the paper those vanish, so every inline color too light to read is darkened,
-- keeping its hue, until it has 4.5:1 contrast with the paper. Dark colors are left alone.
----------------------------------------------------------------------
local function linear(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
local function luminance(r, g, b) return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b) end
UI.luminance = luminance

function UI.ContrastOnPaper(r, g, b)
    local p = C.paper
    local lp, lc = luminance(p.r, p.g, p.b), luminance(r, g, b)
    local hi, lo = math.max(lp, lc), math.min(lp, lc)
    return (hi + 0.05) / (lo + 0.05)
end

function UI.ReadableOnPaper(r, g, b)
    local k = 1
    while UI.ContrastOnPaper(r * k, g * k, b * k) < 4.5 and k > 0.05 do k = k * 0.9 end
    return r * k, g * k, b * k
end

function UI:ForPaper(text)
    return (tostring(text or ""):gsub("|c(%x%x)(%x%x)(%x%x)(%x%x)", function(a, rr, gg, bb)
        local r, g, b = tonumber(rr, 16) / 255, tonumber(gg, 16) / 255, tonumber(bb, 16) / 255
        r, g, b = UI.ReadableOnPaper(r, g, b)
        return string.format("|c%s%02x%02x%02x", a, math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
    end))
end

function UI:StatusInk(status)
    if status == "ok" then return C.inkOk, "Done"
    elseif status == "done" then return C.inkInfo, "Sent"
    elseif status == "fail" then return C.inkBad, "Failed"
    elseif status == "timeout" then return C.inkWarn, "No answer"
    elseif status == "waiting" then return C.inkWarn, "Waiting for the connection"
    elseif status == "queued" then return C.paperSoft, "Waiting its turn"
    end
    return C.paperSoft, "Running"
end

-- The same on the wood.
function UI:StatusColor(status)
    if status == "ok" then return C.ok elseif status == "done" then return C.info
    elseif status == "fail" then return C.danger elseif status == "timeout" or status == "waiting" then return C.warn end
    return C.textSoft
end

----------------------------------------------------------------------
-- Confirm: a dialog that names the exact command before it runs.
----------------------------------------------------------------------
StaticPopupDialogs.FOREVERGMPANEL_CONFIRM = {
    text = "%s",
    button1 = YES or "Yes",
    button2 = CANCEL or "Cancel",
    OnAccept = function(self, data) if data and data.run then data.run() end end,
    timeout = 0, whileDead = true, hideOnEscape = true, showAlert = true, preferredIndex = 3,
}

function UI:Confirm(text, run)
    local dialog = StaticPopup_Show("FOREVERGMPANEL_CONFIRM", text)
    if dialog then dialog.data = { run = run } end
end

----------------------------------------------------------------------
-- Shift-clicking an item (or spell) link while an ForeverGMPanel field has focus puts the link in that field.
----------------------------------------------------------------------
if hooksecurefunc and ChatEdit_InsertLink then
    hooksecurefunc("ChatEdit_InsertLink", function(link)
        local f = UI.focused
        if f and f.edit and f.edit:HasFocus() and link then
            f.edit:SetText(link)
            local onChange = f.edit:GetScript("OnTextChanged")
            if onChange then onChange(f.edit, true) end
        end
    end)
end

-- A small "Favorite" pill that stars whatever get() returns ({ id, name }, or nil while there's nothing).
-- b.kind may be changed later (a screen that learns its kind when first opened).
function UI:StarButton(parent, kind, get)
    local b = UI:Button(parent, "Add favorite", 100, "darkpill")
    b.kind = kind
    function b:Refresh()
        local rec = get()
        self:SetEnabled(rec ~= nil)
        self:SetSelected(rec ~= nil and O.Favorites:Has(self.kind, rec.id))
        self:SetLabel(self.selected and "Favorite" or "Add favorite")
    end
    b:SetScript("OnClick", function(self)
        local rec = get()
        if rec then O.Favorites:Toggle(self.kind, rec) end
        self:Refresh()
    end)
    O:Listen("FAVORITES_CHANGED", function(k) if k == b.kind then b:Refresh() end end)
    b:Refresh()
    return b
end
