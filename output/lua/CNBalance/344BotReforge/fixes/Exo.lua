if Server then

Script.Load("lua/bots/LocationContention.lua")

local GetLocationContention = GetLocationContention

-- Build 347 still leaves an ejected or destroyed Exo inside its LocationGroup, which corrupts the group
-- and keeps the alien commander from building in that location for the rest of the match.

local Exo_PerformEject = _G.Exo.PerformEject

local function RemoveExoFromLocation(exo)
    local locationGroup = GetLocationContention():GetLocationGroup(exo:GetLocationName())
    if locationGroup then
        locationGroup:UpdateForEntity(exo, false)
    end
end

function Exo:PerformEject()
    RemoveExoFromLocation(self)
    Exo_PerformEject(self)
end

local Exo_OnKill = _G.Exo.OnKill

function Exo:OnKill(attacker, doer, point, direction)
    RemoveExoFromLocation(self)
    Exo_OnKill(self, attacker, doer, point, direction)
end

end

function Exo:GetSupportAbilityReady()
    return false
end

function Exo:GetSupportAbilityTargetCount()
    return 0
end
