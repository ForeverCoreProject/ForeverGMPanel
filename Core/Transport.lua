----------------------------------------------------------------------
-- ForeverGMPanel - talking to the server.
--
-- TrinityCore has a command channel for addons built in (AddonChannelCommandHandler, Chat.cpp): an addon
-- message on prefix "TrinityCore" whose text is
--     p<echo>             ping: the server answers a<echo>
--     i<echo><command>    run <command> (no leading dot) as this player, with this player's RBAC
-- and the server answers on the same prefix, as a whisper from yourself:
--     a<echo>             acknowledged
--     m<echo><line>       one line of the command's output (one message per line)
--     o<echo> / f<echo>   finished: ok / failed
-- <echo> is four characters chosen by the client, so every reply is matched to the request that caused it.
-- It needs `AddonChannel = 1` in worldserver.conf, the default.
--
-- At login ForeverGMPanel pings on each way an addon message can leave the client (a whisper to yourself, then
-- guild, party, raid) and keeps the first the server answers. If none answers, it falls back to typing
-- ".command" into chat and attributing the system messages that follow; output is then best-effort.
--
-- On the WoW: Forever client the addon channel does not work as shipped: its addon whispers never reach the
-- server (only party, raid and guild addon messages do), and it often raises no CHAT_MSG_ADDON for the server's
-- whispered replies (both found by the ForeverBots add-on on build 70658). So chat is the normal path there,
-- and chat-mode commands run strictly one at a time so each one's output is its own.
----------------------------------------------------------------------
local O = ForeverGMPanel
local T = O:Module("Transport")

T.PREFIX     = "TrinityCore"
T.TIMEOUT    = 10     -- seconds before a request with no o/f is given up
T.PROBE_WAIT = 2.5    -- seconds to wait for a ping's answer on one channel
T.RATE       = 8      -- addon messages per second, at most
T.CHAT_WINDOW = 1.5   -- seconds of system messages credited to a chat-mode command
T.MAX_TEXT   = 255    -- an addon message's limit

T.mode    = "unknown" -- "unknown", "probing", "addon", "chat"
T.channel = nil       -- the addon channel that answered

local pending = {}    -- echo -> request awaiting o/f
local waiting = {}    -- requests made before the probe resolved
local outbox  = {}    -- addon sends waiting for the rate limit
local seq     = 0
local chatReq         -- the chat-mode request collecting system messages
local chatQueue = {}  -- chat-mode requests waiting their turn (one at a time, or their output would mix)
local probe           -- { echo, channel, index, candidates }

----------------------------------------------------------------------
-- Clock and timers (wrapped so tests can drive them)
----------------------------------------------------------------------
function T:Now() return GetTime() end

function T:After(sec, fn)
    if C_Timer and C_Timer.After then return C_Timer.After(sec, fn) end
    local f, left = CreateFrame("Frame"), sec
    f:SetScript("OnUpdate", function(self, dt)
        left = left - dt
        if left <= 0 then self:SetScript("OnUpdate", nil); fn() end
    end)
end

----------------------------------------------------------------------
-- Echo ids: four base-36 characters, never repeating within 1.6 million requests.
----------------------------------------------------------------------
local B36 = "0123456789abcdefghijklmnopqrstuvwxyz"
function T.Echo(n)
    local s = ""
    for _ = 1, 4 do
        local d = n % 36
        s = B36:sub(d + 1, d + 1) .. s
        n = math.floor(n / 36)
    end
    return s
end

local function nextEcho()
    seq = seq % 1679615 + 1   -- 36^4 - 1
    return T.Echo(seq)
end

----------------------------------------------------------------------
-- Sending
----------------------------------------------------------------------
local function rawSendAddon(text, channel)
    local target = channel == "WHISPER" and UnitName("player") or nil
    if C_ChatInfo and C_ChatInfo.SendAddonMessage then
        return C_ChatInfo.SendAddonMessage(T.PREFIX, text, channel, target)
    elseif SendAddonMessage then
        return SendAddonMessage(T.PREFIX, text, channel, target)
    end
end
T.rawSendAddon = rawSendAddon

-- The rate limit: one addon message every 1/RATE seconds, in order.
local pump = CreateFrame("Frame")
local credit = 1
pump:Hide()
pump:SetScript("OnUpdate", function(self, dt)
    credit = math.min(T.RATE, credit + dt * T.RATE)
    while credit >= 1 and #outbox > 0 do
        credit = credit - 1
        local item = table.remove(outbox, 1)
        T.rawSendAddon(item[1], item[2])
    end
    if #outbox == 0 then self:Hide() end
end)

local function queueAddon(text, channel)
    outbox[#outbox + 1] = { text, channel }
    pump:Show()
end
T.queueAddon = queueAddon
function T:OutboxSize() return #outbox end

----------------------------------------------------------------------
-- Requests
----------------------------------------------------------------------
local function finish(req, status)
    if req.finished then return end
    req.status = status
    req.finished = T:Now()
    if req.echo and pending[req.echo] == req then pending[req.echo] = nil end
    if chatReq == req then
        chatReq = nil
        local nextReq = table.remove(chatQueue, 1)
        if nextReq then T.startChat(nextReq) end
    end
    if req.cb then
        local ok, err = pcall(req.cb, req)
        if not ok and geterrorhandler then geterrorhandler()(err) end
    end
    O:Fire("REQUEST_DONE", req)
    O:Fire("LOG_CHANGED", req)
end

-- Over chat nothing ties a system message to the command that caused it except timing, so chat-mode
-- commands go one at a time: each gets CHAT_WINDOW seconds of system messages to itself, then the next goes.
function T.startChat(req)
    req.status, req.started, req.via = "sent", T:Now(), "chat"
    chatReq = req
    -- A whisper to yourself, not SAY: the server parses commands on every chat type, a text it does not take
    -- as a command (no permission, a typo) is not said aloud to everyone near, and a whisper does not need
    -- the hardware event that SAY does outdoors on modern clients.
    SendChatMessage("." .. req.cmd, "WHISPER", nil, UnitName("player"))
    T:After(T.CHAT_WINDOW, function()
        -- Chat gives no ok or fail: the request is "done" and its lines are whatever the server said meanwhile.
        if not req.finished then finish(req, "done") end
    end)
    O:Fire("LOG_CHANGED", req)
end

local function sendChat(req)
    if chatReq and not chatReq.finished then
        req.status, req.via = "queued", "chat"
        chatQueue[#chatQueue + 1] = req
        O:Fire("LOG_CHANGED", req)
        return
    end
    T.startChat(req)
end
function T:ChatQueueSize() return #chatQueue end

local function sendAddon(req)
    local echo = nextEcho()
    req.echo, req.status, req.started, req.via = echo, "sent", T:Now(), "addon"
    pending[echo] = req
    queueAddon("i" .. echo .. req.cmd, T.channel)
    -- The timeout counts from when the message actually leaves the outbox.
    local queued = #outbox / T.RATE
    T:After(T.TIMEOUT + queued, function()
        if pending[echo] == req then finish(req, "timeout") end
    end)
    O:Fire("LOG_CHANGED", req)
end

local function dispatch(req)
    if T.mode == "addon" and #req.cmd + 5 <= T.MAX_TEXT then
        sendAddon(req)
    elseif T.mode == "addon" or T.mode == "chat" then
        sendChat(req)
    else
        req.status = "waiting"
        waiting[#waiting + 1] = req
        if T.mode == "unknown" then T:Probe() end
        O:Fire("LOG_CHANGED", req)
    end
end

-- Normalize what a player typed: no leading dots or spaces, single line.
function T.Clean(cmd)
    cmd = tostring(cmd or ""):gsub("[\r\n]+", " ")
    cmd = cmd:match("^[%s%.!]*(.-)%s*$") or ""
    return cmd
end

-- Run a GM command. `cb(req)` is called when it finishes; req.status is "ok", "fail", "timeout" or, over
-- chat, "done", and req.lines holds the output. Returns the request.
function T:Run(cmd, cb, opts)
    cmd = T.Clean(cmd)
    if cmd == "" then return nil end
    local req = { cmd = cmd, cb = cb, lines = {}, status = "new", created = self:Now(),
                  source = opts and opts.source, label = opts and opts.label, quiet = opts and opts.quiet }
    if O.Log then O.Log:Add(req) end
    dispatch(req)
    return req
end

----------------------------------------------------------------------
-- Receiving
----------------------------------------------------------------------
function T:OnAddonMessage(prefix, text, _channel, _sender)
    if prefix ~= self.PREFIX or type(text) ~= "string" or #text < 5 then return end
    local op, echo = text:sub(1, 1), text:sub(2, 5)
    if probe and echo == probe.echo and op == "a" then
        local ch = probe.channel
        probe = nil
        self:SetMode("addon", ch)
        return
    end
    local req = pending[echo]
    if not req then return end
    if op == "a" then
        req.acked, req.status = true, "running"
    elseif op == "m" then
        req.lines[#req.lines + 1] = text:sub(6)
        O:Fire("REQUEST_OUTPUT", req)
    elseif op == "o" then
        finish(req, "ok")
    elseif op == "f" then
        finish(req, "fail")
    end
end

local function collecting()
    local req = chatReq
    if req and not req.finished and T:Now() - req.started <= T.CHAT_WINDOW then return req end
end

function T:OnSystemMessage(text)
    local req = collecting()
    if req then
        req.lines[#req.lines + 1] = text
        O:Fire("REQUEST_OUTPUT", req)
    end
end

-- A chat frame filter: hide the system messages of a background request (a ticket refresh) from chat. What
-- the GM ran by hand still prints, as it would have had they typed it.
function T:ShouldHide(text)
    local req = collecting()
    return req ~= nil and req.quiet == true
end

----------------------------------------------------------------------
-- The probe
----------------------------------------------------------------------
function T:SetMode(mode, channel)
    self.mode, self.channel = mode, channel
    -- What the GM asked for while connecting goes out first, before anything a listener starts (a
    -- background refresh) on hearing about the connection.
    local list = waiting
    waiting = {}
    for _, req in ipairs(list) do dispatch(req) end
    O:Fire("TRANSPORT_CHANGED", mode, channel)
end

local function candidates()
    local out = { "WHISPER" }
    if IsInGuild and IsInGuild() then out[#out + 1] = "GUILD" end
    if IsInRaid and IsInRaid() then
        out[#out + 1] = "RAID"
    elseif (IsInGroup and IsInGroup()) or (GetNumGroupMembers and GetNumGroupMembers() > 0) then
        out[#out + 1] = "PARTY"
    end
    return out
end

local function tryNext()
    local p = probe
    if not p then return end
    p.index = p.index + 1
    local ch = p.candidates[p.index]
    if not ch then
        probe = nil
        if O:Setting("transport") == "addon" then
            T:SetMode("unknown", nil)
            O:Print("The server did not answer on the addon channel. Check AddonChannel = 1 in worldserver.conf, then /fgm probe.")
        else
            T:SetMode("chat", nil)
        end
        return
    end
    p.echo, p.channel = nextEcho(), ch
    T.rawSendAddon("p" .. p.echo, ch)
    local echo = p.echo
    T:After(T.PROBE_WAIT, function()
        if probe == p and p.echo == echo then tryNext() end
    end)
end

-- Find out how to reach the server. `force` re-tests even when a mode is already chosen.
function T:Probe(force)
    if self.mode == "probing" then return end
    if not force and (self.mode == "addon" or self.mode == "chat") then return end
    if O:Setting("transport") == "chat" then
        self:SetMode("chat", nil)
        return
    end
    self.mode = "probing"
    O:Fire("TRANSPORT_CHANGED", "probing")
    probe = { index = 0, candidates = candidates() }
    tryNext()
end

-- A sentence for the UI.
function T:Describe()
    if self.mode == "addon" then
        return "Connected through the addon channel", "ok"
    elseif self.mode == "chat" then
        return "Using chat commands: the addon channel did not answer (the Forever client drops addon whispers)", "warn"
    elseif self.mode == "probing" then
        return "Testing the connection to the server...", "info"
    end
    return "Not connected yet", "warn"
end

function T:Init()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        C_ChatInfo.RegisterAddonMessagePrefix(self.PREFIX)
    elseif RegisterAddonMessagePrefix then
        RegisterAddonMessagePrefix(self.PREFIX)
    end
    O:On("CHAT_MSG_ADDON", function(_, ...) T:OnAddonMessage(...) end)
    O:On("CHAT_MSG_SYSTEM", function(_, text) T:OnSystemMessage(text) end)
    if ChatFrame_AddMessageEventFilter then
        ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", function(_, _, text) return T:ShouldHide(text) end)
    end
    local started = false
    O:On("PLAYER_ENTERING_WORLD", function()
        if started then return end
        started = true
        T:After(2, function() T:Probe() end)
    end)
end

-- Tests only: forget everything.
function T:_Reset()
    pending, waiting, outbox, seq, chatReq, probe, chatQueue = {}, {}, {}, 0, nil, nil, {}
    credit = 1
    self.mode, self.channel = "unknown", nil
end
