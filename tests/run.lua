-- Headless tests: lua tests/run.lua (from the repository root).
local root = arg and arg[1] or "."
package.path = root .. "/tests/?.lua;" .. package.path
local W = require("wow")

local passed, failed = 0, 0
local function check(cond, what)
    if cond then passed = passed + 1 else failed = failed + 1; print("FAIL: " .. what) end
end
local function eq(a, b, what) check(a == b, what .. " (got " .. tostring(a) .. ", want " .. tostring(b) .. ")") end

W.load(root)
local O = Overseer
W.fire("ADDON_LOADED", "Overseer")
check(O.started, "boot ran")
eq(W.prefix, "TrinityCore", "the addon channel prefix is registered")
for _, msg in ipairs(W.printed) do check(not msg:find("could not start"), "every module started: " .. msg) end

------------------------------------------------------------------ the catalog
local ids = {}
for _, a in ipairs(O.Catalog.actions) do
    check(not ids[a.id], "unique action id " .. a.id)
    ids[a.id] = true
    check(O.UI:Room(a.room) ~= nil, a.id .. ": room " .. tostring(a.room) .. " exists")
    local found = false
    for _, e in ipairs(O.UI:Room(a.room) and O.UI:Room(a.room).entries or {}) do if e.id == a.entry then found = true end end
    check(found, a.id .. ": entry " .. tostring(a.entry) .. " exists in room " .. a.room)
    -- Every {key} in the template has a field, and every field appears in the template.
    for key in a.cmd:gmatch("{([%w_]+)}") do
        local has = false
        for _, f in ipairs(a.fields or {}) do if f.key == key then has = true end end
        check(has, a.id .. ": {" .. key .. "} has a field")
    end
    for _, f in ipairs(a.fields or {}) do check(a.cmd:find("{" .. f.key .. "}", 1, true) ~= nil, a.id .. ": field " .. f.key .. " is used") end
    -- Filled with sample values it renders a command with nothing left unresolved.
    local values = {}
    for _, f in ipairs(a.fields or {}) do
        values[f.key] = f.type == "number" and "5" or (f.type == "choice" and f.options[1].value or (f.type == "player" and "Arthas" or "word"))
    end
    local cmd, why = O.Catalog:Render(a, values)
    check(cmd ~= nil and not cmd:find("[{}]"), a.id .. " renders (" .. tostring(cmd or why) .. ")")
end
-- Every room entry without a custom screen has at least one action.
for _, r in ipairs(O.UI.ROOMS) do
    for _, e in ipairs(r.entries) do
        if not e.screen then check(#O.Catalog:For(r.id, e.id) > 0, "entry " .. r.id .. "/" .. e.id .. " has actions") end
    end
end

local A = O.Catalog.byId
eq(O.Catalog:Render(A["md.banchar"], { name = "Arthas", duration = "7d", reason = "spamming trade" }),
   "ban character Arthas 7d spamming trade", "ban renders in TrinityCore's order")
eq(O.Catalog:Render(A["pl.revive"], {}), "revive", "an empty optional player acts on the target")
eq(O.Catalog:Render(A["md.kick"], { name = "Arthas" }), "kick Arthas", "an empty optional reason is dropped")
eq(O.Catalog:Render(A["it.mail"], { name = "Jaina", subject = 'Say "hi"', body = "Welcome" }),
   [[send mail Jaina "Say 'hi'" "Welcome"]], "quoted fields are quoted, inner quotes softened")
eq(O.Catalog:Render(A["tr.xyz"], { x = "1", y = "2" }), "go xyz 1 2", "optional trailing numbers are dropped")
eq(O.Catalog:Render(A["me.speed"], {}), "modify speed all 1", "a default fills an empty required field")
local _, why = O.Catalog:Render(A["pl.summon"], {})
check(why and why:find("needed"), "a missing required field is refused")
_, why = O.Catalog:Render(A["pl.level"], { name = "Arthas", level = "abc" })
check(why and why:find("number"), "a non-number is refused")
_, why = O.Catalog:Render(A["pl.appear"], { name = "Two Words" })
check(why and why:find("spaces"), "a name with spaces is refused")
eq(O.Catalog:Render(A["wd.announce"], { text = "100% off" }), "announce 100% off", "a percent sign survives the template")
check(#O.Catalog:Search("ban") >= 4, "search finds the ban actions")
check(#O.Catalog:Search("reload loot") == 1, "search needs every word")
check(#O.Catalog:Search("zzzz") == 0, "search can find nothing")

------------------------------------------------------------------ items
local it = O.Items.ParseLine("19019 - |cffffffff|Hitem:19019::::::::::::|h[Thunderfury, Blessed Blade of the Windseeker]|h|r")
eq(it and it.id, 19019, "a lookup line's id")
eq(it and it.name, "Thunderfury, Blessed Blade of the Windseeker", "a lookup line's name, comma and all")
eq(O.Items.ParseLine("Only the first 50 results are shown."), nil, "the result-cap line is not an item")
local set = O.Items.ParseSetLine("209 - |cffffffff|Hitemset:209|h[Judgement Armor ]|h|r")
eq(set and set.id, 209, "a set line's id")
eq(set and set.name, "Judgement Armor", "a set line's name, without the trailing space")
eq(O.Items.Direct("19019").id, 19019, "a typed number is the item")
eq(O.Items.Direct("|cffa335ee|Hitem:19019::::|h[Thunderfury]|h|r").id, 19019, "a pasted link is the item")
eq(O.Items.Direct("Thunderfury"), nil, "a name is not direct")
eq(O.Items:GiftCommand(19019, "Jaina", 2, "bags"), "additem to Jaina 19019 2", "gift into bags")
eq(O.Items:GiftCommand(19019, "Jaina", 1, "mail", "", ""), [[send items Jaina "A gift" "From the game masters." 19019:1]],
   "gift by mail with default words")
check(select(2, O.Items:GiftCommand(19019, "", 1, "bags")) ~= nil, "a gift needs a recipient")
check(select(2, O.Items:GiftCommand(19019, "Jaina", 0, "bags")) ~= nil, "a gift needs a count of 1 or more")
check(select(2, O.Items:GiftCommand(19019, "Jaina", 1.5, "bags")) ~= nil, "a gift needs a whole count")
eq(O.Items:SetGiftCommand({ id = 209, name = "Judgement" }, "Jaina", "bags"), "additem set 209", "a set into bags")
check(select(2, O.Items:SetGiftCommand({ id = 209 }, "Jaina", "mail")) ~= nil, "a set can't be mailed without its pieces")

------------------------------------------------------------------ the transport
local T = O.Transport
eq(T.mode, "unknown", "no mode before login")
eq(T.Clean("  ..gm on  "), "gm on", "leading dots and spaces are dropped")
eq(T.Echo(1), "0001", "echo ids are four characters")
eq(T.Echo(36 * 36 * 36 * 36 - 1), "zzzz", "the last echo id")

-- A command made before the connection is known waits, and the probe starts.
W.fire("PLAYER_ENTERING_WORLD")
local early = T:Run(".gm on")
eq(early.status, "waiting", "a command before the probe waits")
W.advance(2.1)
eq(T.mode, "probing", "the probe started after login")
local ping = W.sent[#W.sent]
check(ping and ping.text:match("^p%w%w%w%w$") and ping.channel == "WHISPER" and ping.target == "Gamemaster",
      "the first ping is a whisper to yourself")
W.reply("a" .. ping.text:sub(2, 5))
eq(T.mode, "addon", "an answered ping selects the addon channel")
eq(T.channel, "WHISPER", "on the channel that answered")
W.advance(0.3)
local sentEarly = W.sent[#W.sent]
check(sentEarly and sentEarly.text:match("^i%w%w%w%wgm on$"), "the waiting command is sent once connected")
local echo = sentEarly.text:sub(2, 5)
local done
early.cb = function(req) done = req end
W.reply("a" .. echo)
eq(early.status, "running", "an ack marks it running")
W.reply("m" .. echo .. "GM mode is ON")
W.reply("o" .. echo)
eq(early.status, "ok", "o finishes it ok")
eq(early.lines[1], "GM mode is ON", "its output is kept")
check(done == early, "the callback ran")
eq(O.State:Get("gm"), true, "a successful 'gm on' from anywhere sets the state")

-- Replies for an unknown echo are ignored; a failure is a failure.
W.reply("oZZZZ")
local bad = T:Run("npc set level 999")
W.advance(0.3)
local becho = W.sent[#W.sent].text:sub(2, 5)
W.reply("m" .. becho .. "Incorrect syntax.")
W.reply("f" .. becho)
eq(bad.status, "fail", "f finishes it failed")

-- No answer at all times out.
local lost = T:Run("server info")
W.advance(T.TIMEOUT + 1)
eq(lost.status, "timeout", "an unanswered command times out")

-- The rate limit spreads a burst over time instead of sending it at once.
local before = #W.sent
for i = 1, 20 do T:Run("additem 6948 " .. i) end
W.advance(0.05)
check(#W.sent - before <= 2, "a burst is not sent all at once (" .. (#W.sent - before) .. ")")
W.advance(3)
eq(#W.sent - before, 20, "the whole burst is sent in the end")

-- Too long for one addon message: it goes by chat instead.
local long = T:Run("announce " .. string.rep("x", 300))
eq(long.via, "chat", "an over-long command falls back to chat")
check(W.chat[#W.chat].kind == "WHISPER" and W.chat[#W.chat].target == "Gamemaster", "chat commands whisper yourself, never SAY")

-- Probing again with no answer anywhere falls back to chat; output is collected from system messages.
T:Probe(true)
W.advance(T.PROBE_WAIT * 2 + 0.2)
eq(T.mode, "chat", "no answer on any channel falls back to chat")
local viaChat = T:Run("gps")
eq(W.chat[#W.chat].text, ".gps", "chat mode types the dot command")
W.fire("CHAT_MSG_SYSTEM", "You are at Stormwind")
W.advance(T.CHAT_WINDOW + 0.1)
eq(viaChat.status, "done", "a chat command ends 'done'")
eq(viaChat.lines[1], "You are at Stormwind", "system messages in its window are its output")
W.fire("CHAT_MSG_SYSTEM", "Unrelated later message")
eq(#viaChat.lines, 1, "messages after its window are not")

-- With a guild, the probe tries guild after whisper.
W.inGuild = true
T:Probe(true)
W.advance(T.PROBE_WAIT + 0.1)
local second = W.sent[#W.sent]
eq(second.channel, "GUILD", "the second ping is on guild")
W.reply("a" .. second.text:sub(2, 5))
eq(T.channel, "GUILD", "and guild is kept when it answers")

------------------------------------------------------------------ the log
check(#O.Log:Entries() >= 5, "the log holds this session's commands")
eq(O.Log:Entries(1)[1], viaChat.cb == nil and O.Log.session[#O.Log.session] or nil, "newest first")
O.Log:Save()
check(#O.db.log > 0, "the log is saved at logout")

------------------------------------------------------------------ the UI: every room and entry opens
for _, r in ipairs(O.UI.ROOMS) do
    for _, e in ipairs(r.entries) do
        local ok, err = pcall(O.Window.Open, O.Window, r.id, e.id)
        check(ok, "open " .. r.id .. "/" .. e.id .. (ok and "" or (": " .. tostring(err))))
    end
end
W.target = "Thrall"
local ok, err = pcall(O.Window.OpenPlayer, O.Window, nil)
check(ok, "the player card opens for the target" .. (ok and "" or (": " .. tostring(err))))
ok, err = pcall(O.Window.OpenSearch, O.Window, "ban")
check(ok, "search opens with a query" .. (ok and "" or (": " .. tostring(err))))

-- The gift screen end to end: pick an item, send it to the target.
local gift = O.Window:Open("items", "gift")
gift.search:SetText("19019")
gift:Find()
check(gift.selected and gift.selected.id == 19019, "a typed id selects the item")
check(gift.model:IsShown(), "wearable gear shows the model preview")
check(gift.tip:IsShown(), "the item tooltip preview shows")
eq(gift.who:GetText(), "Thrall", "the recipient defaults to the target")
gift.count:SetText("3")
gift:Preview()
eq(gift.cmd:GetText(), ".additem to Thrall 19019 3", "the gift command is previewed")
local sends = #W.sent
gift:Gift()
W.advance(0.3)
check(#W.sent > sends and W.sent[#W.sent].text:find("additem to Thrall 19019 3", 1, true), "Gift sends the command")
eq(O.Items:Recent()[1].id, 19019, "a gifted item is remembered")

-- A destructive action card asks first and runs only on Yes.
local list = O.Window:Open("moderation", "bans")
local card = list.cards["md.banchar"]
for _, b in ipairs(card.blocks) do
    if b.field.key == "name" then b.widget:SetText("Arthas") elseif b.field.key == "reason" then b.widget:SetText("botting") end
end
sends = #W.sent
W.popup = nil
list:Run(card)
check(W.popup and W.popup:find("ban character Arthas 1d botting", 1, true), "a ban asks, naming the command")
W.advance(0.3)
eq(#W.sent, sends, "nothing is sent before Yes")

------------------------------------------------------------------ the GM bar moves by any part of it
local bar = OverseerBar
check(bar and bar:IsShown(), "the GM bar is shown by default")
local dragBg = bar.__scripts.OnDragStart and bar.__scripts.OnDragStop
check(dragBg ~= nil, "the bar's background starts a drag")
local buttons, draggableButtons = 0, 0
-- Every button laid on the bar drags it too: find them by the toggles and the crest the bar keeps.
for _, b in ipairs(bar.toggles or {}) do
    buttons = buttons + 1
    if b.__scripts.OnDragStart then draggableButtons = draggableButtons + 1 end
end
check(buttons > 0 and draggableButtons == buttons, "the toggle buttons drag the bar too")
O.db.bar.left, O.db.bar.top = nil, nil
bar.__scripts.OnDragStart(bar)
bar.__scripts.OnDragStop(bar)
eq(O.db.bar.left, 100, "dropping the bar saves where it is")

------------------------------------------------------------------
print(string.format("%d passed, %d failed", passed, failed))
os.exit(failed == 0 and 0 or 1)
