local kAlwaysShowDoerTracers = debug.getupvaluex(CreateTracer, "kAlwaysShowDoerTracers")

kAlwaysShowDoerTracers["VolleyRappel"] = true

local baseGetOutlinePlayers = Client.GetOutlinePlayers

function Client.GetOutlinePlayers()

    if Client.GetLocalClientTeamNumber() == kSpectatorIndex then
        return false
    end

    return baseGetOutlinePlayers()

end

local baseToggleOutlinePlayers = Client.ToggleOutlinePlayers

function Client.ToggleOutlinePlayers()

    if Client.GetLocalClientTeamNumber() ~= kSpectatorIndex then
        baseToggleOutlinePlayers()
    end

end