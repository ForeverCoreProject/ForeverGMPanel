----------------------------------------------------------------------
-- Overseer - Settings.
----------------------------------------------------------------------
local O = Overseer
local UI = O.UI
local C = O.Colors

UI:Screen("settings", { Build = function(parent)
    local s = CreateFrame("Frame", nil, parent)
    local card = UI:Card(s, "Settings")
    card:SetPoint("TOPLEFT", 0, 0)
    card:SetPoint("BOTTOMRIGHT", 0, 0)
    local body = card.body
    local y = 0

    local function row(label, help, widget)
        local l = UI:Text(body, 13, "medium", C.paperInk)
        l:SetPoint("TOPLEFT", 0, -y)
        l:SetText(label)
        widget:SetPoint("TOPLEFT", 260, -y + 4)
        if help then
            local h = UI:Text(body, 11, "caption", C.paperSoft)
            h:SetPoint("TOPLEFT", 0, -y - 18)
            h:SetPoint("RIGHT", body, "RIGHT", 0, 0)
            h:SetWordWrap(true)
            h:SetText(help)
        end
        y = y + 56
    end

    local function yesno(get, set)
        local ch = UI:Choice(body, { { value = true, label = "Yes" }, { value = false, label = "No" } }, get(), set)
        s.refresh = s.refresh or {}
        s.refresh[#s.refresh + 1] = function() ch:SetValue(get()) end
        return ch
    end

    row("Ask before destructive actions", "Bans, kicks, resets, deletes and shutdowns show the exact command and wait for Yes.",
        yesno(function() return O:Setting("confirmDanger") end, function(v) O:SetSetting("confirmDanger", v) end))

    local transport = UI:Choice(body, { { value = "auto", label = "Automatic" }, { value = "addon", label = "Addon channel" },
                                        { value = "chat", label = "Chat commands" } },
        O:Setting("transport"), function(v) O:SetSetting("transport", v); O.Transport:Probe(true) end)
    row("Connection", "Automatic tries TrinityCore's addon channel and falls back to typing commands into chat.", transport)

    row("Show the GM bar", "The small bar of toggles for use while playing. /ov bar also shows and hides it.",
        yesno(function() return O.db.bar.shown end, function(v) O.Bar:SetShown(v) end))

    row("Show the minimap button", nil,
        yesno(function() return not O.db.minimap.hide end, function(v) O.Minimap:SetShown(v) end))

    local scale = UI:Choice(body, { { value = 0.85, label = "Small" }, { value = 1, label = "Normal" }, { value = 1.15, label = "Large" } },
        O:Setting("scale"), function(v) O:SetSetting("scale", v) end)
    row("Window size", nil, scale)

    local reset = UI:Button(body, "Reset window position", 170, "quiet", function() O.Window:ResetPosition() end)
    row("Window position", "Puts the window back in the middle of the screen.", reset)

    local ver = UI:Text(body, 11, "caption", C.paperSoft)
    ver:SetPoint("BOTTOMLEFT", 0, 0)
    ver:SetText("Overseer " .. O.VERSION .. "  \194\183  look and feel from GuildOS by Chehul (MIT)")

    function s:OnOpen() for _, fn in ipairs(self.refresh or {}) do fn() end end
    return s
end })
