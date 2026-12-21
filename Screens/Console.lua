----------------------------------------------------------------------
-- ForeverGMPanel - Console: every command ForeverGMPanel has run, with its full output, and a box to run any
-- command at all (the catalog covers the common ones; this covers the other several hundred).
-- Up and Down in the box walk back through what you typed. Click an entry to put its command back in.
----------------------------------------------------------------------
local O = ForeverGMPanel
local UI = O.UI
local C = O.Colors

UI:Screen("console", { Build = function(parent)
    local s = CreateFrame("Frame", nil, parent)
    s.history, s.histPos = {}, 0

    local runRow = CreateFrame("Frame", nil, s)
    runRow:SetPoint("BOTTOMLEFT", 0, 0)
    runRow:SetPoint("BOTTOMRIGHT", 0, 0)
    runRow:SetHeight(UI.FIELD)
    local dot = UI:Text(runRow, 14, "mono", C.gold)
    dot:SetPoint("LEFT", 2, 0)
    dot:SetText(".")
    s.input = UI:Input(runRow, 300, { placeholder = "Any GM command, e.g. lookup spell fireball   (Enter runs it)",
        onEnter = function(t) s:RunInput(t) end })
    s.input:SetPoint("LEFT", dot, "RIGHT", 6, 0)
    s.input:SetPoint("RIGHT", runRow, "RIGHT", -170, 0)
    local run = UI:Button(runRow, "Run", 70, "primary", function() s:RunInput(s.input:GetText()) end)
    run:SetPoint("LEFT", s.input, "RIGHT", 6, 0)
    local clear = UI:Button(runRow, "Clear log", 84, "dark", function() O.Log:Clear() end)
    clear:SetPoint("LEFT", run, "RIGHT", 6, 0)

    s.input.edit:SetScript("OnKeyDown", function(_, key)
        if key == "UP" or key == "DOWN" then
            local n = #s.history
            if n == 0 then return end
            s.histPos = math.max(1, math.min(n + 1, s.histPos + (key == "UP" and -1 or 1)))
            s.input:SetText(s.history[s.histPos] or "")
        end
    end)

    local well = UI:Panel(s, "well")
    well:SetPoint("TOPLEFT", 0, 0)
    well:SetPoint("BOTTOMRIGHT", runRow, "TOPRIGHT", 0, 8)
    s.scroll, s.child = UI:Scroll(well)
    s.scroll:SetPoint("TOPLEFT", 8, -8)
    s.scroll:SetPoint("BOTTOMRIGHT", -6, 8)
    s.blocks = {}

    local function block(i)
        local b = s.blocks[i]
        if b then return b end
        b = CreateFrame("Button", nil, s.child)
        b.head = UI:Text(b, 12, "mono", C.text)
        b.head:SetPoint("TOPLEFT", 0, 0)
        b.head:SetPoint("RIGHT", 0, 0)
        b.body = UI:Text(b, 11, "mono", C.textSoft)
        b.body:SetPoint("TOPLEFT", 14, -16)
        b.body:SetWordWrap(true)
        b.body:SetJustifyV("TOP")
        b:SetScript("OnClick", function(self) if self.req then s.input:SetText(self.req.cmd); s.input:SetFocus() end end)
        UI:Tooltip(b, "Click to put this command back in the box")
        s.blocks[i] = b
        return b
    end

    function s:RunInput(t)
        t = O.Transport.Clean(t)
        if t == "" then return end
        if self.history[#self.history] ~= t then self.history[#self.history + 1] = t end
        self.histPos = #self.history + 1
        O.Transport:Run(t, nil, { source = "console" })
        self.input:SetText("")
        self.input:SetFocus()
    end

    function s:Paint()
        local width = self.scroll:ContentWidth()
        local entries = O.Log:Entries(150)
        local y = 0
        for i, req in ipairs(entries) do
            local b = block(i)
            b.req = req
            local col = UI:StatusColor(req.status)
            local _, word = UI:StatusInk(req.status)
            local label = req.label and ("   " .. O:ColorCode(C.labelDim) .. req.label .. "|r") or ""
            b.head:SetText(string.format("%s%s|r  %s  %s.%s|r%s", O:ColorCode(col), word, req.time or "",
                O:ColorCode(C.gold2), req.cmd, label))
            b.body:SetWidth(width - 14)
            b.body:SetText(table.concat(req.lines or {}, "\n"))
            local h = 16 + ((req.lines and #req.lines > 0) and math.ceil(b.body:GetStringHeight()) + 4 or 0)
            b:SetSize(width, h)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", 0, -y)
            b:Show()
            y = y + h + 8
        end
        for i = #entries + 1, #self.blocks do self.blocks[i]:Hide() end
        self.scroll:SetContentHeight(y)
    end

    function s:OnOpen() self:Paint(); self.input:SetFocus() end
    local function repaint() if s:IsVisible() then s:Paint() end end
    O:Listen("LOG_CHANGED", repaint)
    O:Listen("REQUEST_OUTPUT", repaint)
    s.scroll:HookScript("OnSizeChanged", repaint)
    return s
end })
