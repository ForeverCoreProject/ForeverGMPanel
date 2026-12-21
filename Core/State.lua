----------------------------------------------------------------------
-- ForeverGMPanel - what we know of the GM's own state (GM mode, visible, fly, ...).
-- The server has no "tell me my toggles" command, so this is what ForeverGMPanel last set successfully. Unknown
-- until set; the GM bar shows unknown toggles dimmed. A server-side bridge can fill it properly later.
----------------------------------------------------------------------
local O = ForeverGMPanel
local State = O:Module("State")

-- action id -> state key
State.TOGGLES = {
    ["me.gm"] = "gm", ["me.visible"] = "visible", ["me.fly"] = "fly", ["me.chat"] = "chat",
    ["me.whispers"] = "whispers", ["me.god"] = "god", ["me.cooldown"] = "cooldown",
    ["me.casttime"] = "casttime", ["me.power"] = "power", ["me.waterwalk"] = "waterwalk", ["me.taxi"] = "taxi",
}
State.values = {}

function State:Get(key) return self.values[key] end

function State:Set(key, value)
    if self.values[key] == value then return end
    self.values[key] = value
    O:Fire("STATE_CHANGED", key, value)
end

-- Run a toggle action to `on` (true/false); the state follows when the server says ok.
function State:Toggle(actionId, on)
    local action = O.Catalog.byId[actionId]
    local key = self.TOGGLES[actionId]
    if not action or not key then return end
    local cmd = O.Catalog:Render(action, { state = on and "on" or "off" })
    O.Transport:Run(cmd, function(req)
        if req.status == "ok" or req.status == "done" then State:Set(key, on) end
    end, { source = "toggle", label = action.label })
end

function State:Flip(actionId)
    local key = self.TOGGLES[actionId]
    if key then self:Toggle(actionId, not self.values[key]) end
end

function State:Init()
    -- A toggle run from an action card or the console counts too.
    O:Listen("REQUEST_DONE", function(req)
        if not (req.status == "ok" or req.status == "done") then return end
        for id, key in pairs(State.TOGGLES) do
            local a = O.Catalog.byId[id]
            local base = a.cmd:gsub(" {state}", "")
            local v = req.cmd:match("^" .. base:gsub("%p", "%%%0") .. " (%a+)$")
            if v == "on" then State:Set(key, true) elseif v == "off" then State:Set(key, false) end
        end
    end)
end
