local cos = math.cos
local sin = math.sin

-- Build 347 defines no Harvester:GetEngagementPointOverride, so bots shoot at the harvester origin.

function Harvester:GetEngagementPointOverride()
    local yaw = self:GetAngles().yaw
    local radius = self:GetIsBuilt() and -0.4 or -1.7
    local height = self:GetIsBuilt() and 1.8 or 1.5
    return self:GetOrigin() + Vector(sin(yaw) * radius, height, cos(yaw) * radius)
end
