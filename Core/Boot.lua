----------------------------------------------------------------------
-- Overseer - start: once the saved variables are in, initialize every module in load order.
----------------------------------------------------------------------
local O = Overseer

O:On("ADDON_LOADED", function(_, name)
    if name ~= "Overseer" or O.started then return end
    O.started = true
    O:InitDB()
    for _, mod in ipairs(O.modules) do
        if mod.Init then
            local ok, err = pcall(mod.Init, mod)
            if not ok then O:Print("could not start " .. tostring(mod.name) .. ": " .. tostring(err)) end
        end
    end
end)

BINDING_HEADER_OVERSEER = "Overseer"
BINDING_NAME_OVERSEER_TOGGLE = "Open or close Overseer"
