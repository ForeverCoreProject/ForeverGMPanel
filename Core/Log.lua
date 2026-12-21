----------------------------------------------------------------------
-- ForeverGMPanel - the command log: every command run through ForeverGMPanel, what it said and how it ended.
-- Kept in ForeverGMPanelDB.log (newest last), capped at settings.logMax. The request table itself is the entry
-- while the session lasts; what is saved is a plain copy.
----------------------------------------------------------------------
local O = ForeverGMPanel
local Log = O:Module("Log")

Log.session = {}   -- this session's requests, newest last

function Log:Add(req)
    req.time = req.time or (date and date("%H:%M:%S")) or ""
    self.session[#self.session + 1] = req
    local max = O:Setting("logMax") or 300
    while #self.session > max do table.remove(self.session, 1) end
    O:Fire("LOG_CHANGED", req)
end

-- Entries newest first: this session's, then the saved ones from earlier sessions.
function Log:Entries(limit)
    local out = {}
    for i = #self.session, 1, -1 do
        out[#out + 1] = self.session[i]
        if limit and #out >= limit then return out end
    end
    local saved = O.db and O.db.log or {}
    for i = #saved, 1, -1 do
        out[#out + 1] = saved[i]
        if limit and #out >= limit then return out end
    end
    return out
end

function Log:Clear()
    self.session = {}
    if O.db then O.db.log = {} end
    O:Fire("LOG_CHANGED")
end

-- At logout: fold this session into the saved log.
function Log:Save()
    if not O.db then return end
    local saved = O.db.log
    for _, req in ipairs(self.session) do
        saved[#saved + 1] = {
            cmd = req.cmd, status = req.status, lines = req.lines, label = req.label,
            time = req.time, old = true,
        }
    end
    local max = O:Setting("logMax") or 300
    while #saved > max do table.remove(saved, 1) end
end

function Log:Init()
    O:On("PLAYER_LOGOUT", function() Log:Save() end)
end
