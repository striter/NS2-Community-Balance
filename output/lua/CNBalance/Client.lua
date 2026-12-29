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

local baseOnProcessGameInput = Client.OnProcessGameInput

local darkVisionLastFrame = false

function Client.OnProcessGameInput(input)

    baseOnProcessGameInput(input)

    local darkVisionPressed = bit.band(input.commands, Move.ToggleFlashlight) ~= 0

    if not darkVisionLastFrame and darkVisionPressed and not Client.GetIsControllingPlayer() then
        Alien.ToggleSpectateDarkVision()
    end

    darkVisionLastFrame = darkVisionPressed

end