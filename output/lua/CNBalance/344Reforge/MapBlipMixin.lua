-- ======= Copyright (c) 2003-2011, Unknown Worlds Entertainment, Inc. All rights reserved. =======
--
-- lua\MapBlipMixin.lua
--
--    Created by:   Brian Cronin (brianc@unknownworlds.com)
--    Modified by: Mats Olsson (mats.olsson@matsotech.se)
--
-- Creates a mapblip for an entity that may have one.
--
-- Also marks a mapblip as dirty for later updates if it changes, by
-- listening on SetLocation, SetAngles and SetSighted calls.
--
-- ========= For more information, visit us at http://www.unknownworlds.com =====================

Script.Load("lua/FogOfWarEntity.lua")

-- Must follow the load above: FogOfWarEntity assigns the shipped 1 s lifetime itself.
kFogPlayerBlipLifetime = 5
kFogDrifterMACBlipLifetime = kFogPlayerBlipLifetime

MapBlipMixin = CreateMixin( MapBlipMixin )
MapBlipMixin.type = "MapBlip"

--
-- Listen on the state that the mapblip depends on
--
MapBlipMixin.expectedCallbacks =
{
    SetOrigin = "Sets the location of an entity",
    SetAngles = "Sets the angles of an entity",
    SetCoords = "Sets both both location and angles"
}

MapBlipMixin.optionalCallbacks =
{
    GetDestroyMapBlipOnKill = "Return true to destroy map blip when units is killed.",
    OnGetMapBlipInfo = "Override for getting the Map Blip Info",
}

local kFogOfWarEnts_hostToFog = {}
local kFogOfWarEnts_fogToHost = {}
local kFogOfWarEntsPool = {}

-- The enum and the sprite grid both stay on the pinned 344 copy, so a 345 class name is
-- mapped onto a 344 key that already has a row instead of being added to the enum.
local kBlipClassNameAliases = {
    DrifterEgg = "Egg",
    ProwlerEgg = "Egg",
    VokexEgg = "Egg",
}

function MapBlipMixin.GetFogEntityHost(fogEntity)
    local hostId = fogEntity and kFogOfWarEnts_fogToHost[fogEntity:GetId()]
    return hostId and Shared.GetEntity(hostId)
end

kFogOfWarEnabled = true
if Server then

    local stored = Server.GetConfigSetting("fogofwar_enabled")
    if stored ~= nil then
        kFogOfWarEnabled = stored == true or stored == 1 or stored == "true"
    end

    local function DisableAllFogEntities()

        local hosts = {}
        for hostId in pairs(kFogOfWarEnts_hostToFog) do
            table.insert(hosts, hostId)
        end

        for i = 1, #hosts do
            local hostId = hosts[i]
            local fogId = kFogOfWarEnts_hostToFog[hostId]
            -- detach FIRST so IsFogEntityDetached() is true and the stash fires
            kFogOfWarEnts_hostToFog[hostId] = nil
            if fogId then
                kFogOfWarEnts_fogToHost[fogId] = nil
                local fogEntity = Shared.GetEntity(fogId)
                if fogEntity then
                    fogEntity:SetFogEntMapBlipInfo(false)
                end
            end
        end

        while #kFogOfWarEntsPool > 0 do
            local f = kFogOfWarEntsPool[#kFogOfWarEntsPool]
            table.remove(kFogOfWarEntsPool, #kFogOfWarEntsPool)
            DestroyEntity(f)
        end
    end

    function MapBlipMixin.SetFogOfWar(enabled)
        if kFogOfWarEnabled == enabled then return end
        kFogOfWarEnabled = enabled

        if not enabled then
            DisableAllFogEntities()
        end

        Server.SetConfigSetting("fogofwar_enabled", enabled)
        Server.SaveConfigSettings()
    end
end

-- What entities have become dirty.
-- Flushed in the UpdateServer hook by MapBlipMixin.OnUpdateServer
local mapBlipMixinDirtySets = { unique_set(), unique_set() }
local mapBlipMixinDirtyIndex = 1
local mapBlipMixinDirtyTable = mapBlipMixinDirtySets[1]

--
-- Update all dirty mapblips
--
local function MapBlipMixinOnUpdateServer()
    PROFILE("MapBlipMixin:OnUpdateServer")

    -- Swap out the dirty set so marks added during the flush
    -- (via MapBlip:Update) survive to the next tick.
    local flushed = mapBlipMixinDirtyTable
    mapBlipMixinDirtyIndex = 3 - mapBlipMixinDirtyIndex
    mapBlipMixinDirtyTable = mapBlipMixinDirtySets[mapBlipMixinDirtyIndex]
    mapBlipMixinDirtyTable:Clear()

    for entityId in flushed:Iterate() do
        local entity = Shared.GetEntity(entityId)
        local mapBlip = entity and entity.mapBlipId and Shared.GetEntity(entity.mapBlipId)
        if mapBlip then
            mapBlip:Update(entity) -- Pass the owner, so we do not refetch it
        end

    end
end


local function CreateMapBlip(self, blipType, blipTeam, _)

    local mapName = MapBlip.kMapName
    --special mapblips
    if self:isa("Player") then
        mapName = PlayerMapBlip.kMapName
    elseif self:isa("Scan") then
        mapName = ScanMapBlip.kMapName
    end

    local mapBlip = Server.CreateEntity(mapName)
    -- This may fail if there are too many entities.
    if mapBlip then

        mapBlip.isFogOfWarMapBlip = self:isa("FogOfWarEntity")
        mapBlip:SetOwner(self:GetId(), blipType, blipTeam)
        self.mapBlipId = mapBlip:GetId()

    end

end

function MapBlipMixin:__initmixin()
    
    PROFILE("MapBlipMixin:__initmixin")
    
    assert(Server)

    self.lastBlipOrigin = nil
    self.lastBlipAngleYaw = 0
    self.blipIsPlayer = nil
    self.blipClassName = nil
    self.previousSighted = false

    -- Check if the new entity should have a map blip to represent it.
    local success, blipType, blipTeam, isInCombat = self:GetMapBlipInfo()
    if success then
        CreateMapBlip(self, blipType, blipTeam, isInCombat)
    end

    self.mapBlipSyncTick = Shared.GetTime()

end

function MapBlipMixin:OnInitialized()
    if not self:isa("FogOfWarEntity") then
        UpdateEntityForTeamBrains(self)
    end
end

function MapBlipMixin:UpdateBlip()
    local mapBlip = self.mapBlipId and Shared.GetEntity(self.mapBlipId)
    if mapBlip then
        mapBlip:Update(self) -- Pass the owner, so we do not refetch it
    end
end

-- A new entity (or a fog ghost leaving the pool) syncs its blip at once instead of
-- on the next flush, so the blip never shows the stale position for a frame.
local function GetIsBlipInitTick(self)
    return not self.mapBlipSyncTick or Shared.GetTime() - self.mapBlipSyncTick <= 0.1
end

--
-- Intercept the functions that changes the state the mapblip depends on
--
function MapBlipMixin:SetOrigin(orig)
    local lastOrigin = self.lastBlipOrigin
    if lastOrigin ~= orig then
        if lastOrigin then
            VectorCopy(orig, lastOrigin)
        else
            self.lastBlipOrigin = Vector(orig)
        end

        if GetIsBlipInitTick(self) then
            self:UpdateBlip()
        else
            mapBlipMixinDirtyTable:Insert(self:GetId())
        end
    end
end

 -- How much degree we must be off to update map blip (in case we stand still, otherwise SetOrigin will catch up)
local kMinYawDelta = Math.Radians(6)
function MapBlipMixin:SetAngles(angles)
    if self.lastBlipAngleYaw ~= nil then
        local currentYaw = angles.yaw
        local lastYaw = self.lastBlipAngleYaw

        -- Minimap blips, only look for left/right
        local diff = currentYaw - lastYaw
        local absDiff = diff < 0 and -diff or diff
        local isInitTick = GetIsBlipInitTick(self)
        if isInitTick or (currentYaw ~= lastYaw and absDiff >= kMinYawDelta) then
            if isInitTick then
                self:UpdateBlip()
            else
                mapBlipMixinDirtyTable:Insert(self:GetId())
            end
            self.lastBlipAngleYaw = currentYaw
        end
    end
end

function MapBlipMixin:SetCoords(coords)
    mapBlipMixinDirtyTable:Insert(self:GetId())
end

function MapBlipMixin:OnEnterCombat()
    mapBlipMixinDirtyTable:Insert(self:GetId())
end

function MapBlipMixin:OnLeaveCombat()
    mapBlipMixinDirtyTable:Insert(self:GetId())
end

function MapBlipMixin:MarkBlipDirty()
    mapBlipMixinDirtyTable:Insert(self:GetId())
end

function MapBlipMixin:OnConstructionComplete()
    mapBlipMixinDirtyTable:Insert(self:GetId())
end

function MapBlipMixin:OnPowerOn()
    mapBlipMixinDirtyTable:Insert(self:GetId())
end

function MapBlipMixin:OnPowerOff()
    mapBlipMixinDirtyTable:Insert(self:GetId())
end

function MapBlipMixin:OnPhaseGateEntry()
    mapBlipMixinDirtyTable:Insert(self:GetId())
end

function MapBlipMixin:OnUseGorgeTunnel()
    mapBlipMixinDirtyTable:Insert(self:GetId())
end

function MapBlipMixin:OnPreBeacon()
    mapBlipMixinDirtyTable:Insert(self:GetId())
end

function MapBlipMixin:UpdateFogEntity(sighted, lastBlipX, lastBlipZ, lastBlipYaw)

    if not kFogOfWarEnabled or not HasMixin(self, "Team") or self.reentranceOff then
        return nil
    end

    local id = self:GetId()
    local isNewEntity = false
    local fogId = kFogOfWarEnts_hostToFog[id]
    local f = fogId and Shared.GetEntity(fogId)

    assert(not self:isa("FogOfWarEntity"))

    local teamNumber = self:GetTeamNumber()
    local alive = HasMixin(self, "Live") and self:GetIsAlive()
    if sighted or not alive or not ((teamNumber == kTeam1Index or teamNumber == kTeam2Index)) then

        if f and f:IsMapBlipVisible() then
            f:SetFogEntMapBlipInfo(false)
        end

        return nil
    end

    if not f then
        if #kFogOfWarEntsPool > 0 then
            f = kFogOfWarEntsPool[#kFogOfWarEntsPool]
            table.remove(kFogOfWarEntsPool, #kFogOfWarEntsPool)
        else
            isNewEntity = true
            f = CreateEntity(FogOfWarEntity.kMapName)
        end

    end

    if not f then
        return nil
    end

    local isPlayer = self:isa("Player")
    local _, blipType = self:GetMapBlipInfo()
    f:SetFogEntMapBlipInfo(true, blipType, teamNumber, GetIsUnitActive(self), isPlayer)

    local orig = Vector(self.GetPositionForMinimap and self:GetPositionForMinimap() or self:GetOrigin())
    if lastBlipX then
        orig.x = lastBlipX
        orig.z = lastBlipZ
    end
    if isPlayer then
        orig.y = self:GetModelOrigin().y -- Model middle, better for LOS check
    elseif not self:isa("PowerPoint") then -- Elevate a bit off the ground anything but powernode (their orig is good)
        orig.y = orig.y + 0.25
    end

    f.reentranceOff = true
    f:SetOrigin(orig)
    local yaw = lastBlipYaw
    if not yaw then
        local fowardNormal = self:GetCoords().zAxis
        yaw = math.atan2(fowardNormal.x, fowardNormal.z)
    end
    f:SetAngles(Angles(0, yaw, 0))

    if isNewEntity then
        f:OnInitializedMapBlipMixin() -- Need to happen AFTER we set the custom host blips

        if not f.mapBlipId then
            -- Couldn't get a mapblip for this fog entity (e.g. hit the entity
            -- limit) -- drop it entirely
            DestroyEntity(f)
            f.reentranceOff = nil
            return nil
        end

        local mapBlip = Shared.GetEntity(f.mapBlipId)
        if mapBlip then
            mapBlip.fogExpireTime = f.fogExpireTime
            mapBlip.isPlayerBlip = f.isPlayerBlip
        end
    else
        -- The ghost's blip re-checks relevancy on SetOwner, which is what decides
        -- ghost creation, hence the reentrancy guard around this.
        local mapBlip = f.mapBlipId and Shared.GetEntity(f.mapBlipId)
        if mapBlip then
            mapBlip.isFogOfWarMapBlip = true
            mapBlip:SetOwner(f:GetId(), blipType, teamNumber)
        end
    end
    f.reentranceOff = nil

    if kFogOfWarEnts_hostToFog[id] ~= f:GetId() then
        kFogOfWarEnts_hostToFog[id] = f:GetId()
        kFogOfWarEnts_fogToHost[f:GetId()] = id
    end

    return f
end

function MapBlipMixin:IsFogEntityDetached()
    assert(self:isa("FogOfWarEntity"))
    return kFogOfWarEnts_fogToHost[self:GetId()] == nil
end

local kMaxQueueSize = 25
function MapBlipMixin:StashFogEntity()

    assert(self:isa("FogOfWarEntity") and self:IsFogEntityDetached())

    self.visible = false
    self.blipType = kMinimapBlipType.CommandStation
    self.blipTeam = kTeamInvalid
    self.isActive = false
    self:SetTeamNumber(kTeamInvalid)

    self.lastBlipOrigin = nil
    self.mapBlipSyncTick = nil

    if #kFogOfWarEntsPool > kMaxQueueSize then
        self:AddTimedCallback(DestroyEntity, 0)
    else
        table.insert(kFogOfWarEntsPool, self)
    end
end

function MapBlipMixin:OnSighted(sighted)

    -- because sighted is always set during each LOS calc, we need to keep track of
    -- what the previous value was so we don't mark it dirty unnecessarily
    if self.previousSighted ~= sighted then
        self.previousSighted = sighted
        mapBlipMixinDirtyTable:Insert(self:GetId())
    end

end

-- Todo: Add per frame time cache
function MapBlipMixin:GetMapBlipInfo()
    PROFILE("MapBlipMixin:GetMapBlipInfo")

    if self.OnGetMapBlipInfo then
        return self:OnGetMapBlipInfo()
    end

    if self.blipIsPlayer == nil then
         self.blipIsPlayer = self:isa("Player")
         self.blipClassName = self:GetClassName()
    end

    local success = false
    local blipType = kMinimapBlipType.Undefined
    local blipTeam = -1
    local isAttacked = HasMixin(self, "Combat") and self:GetIsInCombat()
    local isParasited = HasMixin(self, "ParasiteAble") and self:GetIsParasited()
    local isPlayer = self.blipIsPlayer

    -- World entities
    if not isPlayer and self:isa("Cyst") then

        blipType = kMinimapBlipType.Infestation

        if not self:GetIsConnected() then
            blipType = kMinimapBlipType.InfestationDying
        end

        blipTeam = self:GetTeamNumber()
        isAttacked = false

    elseif not isPlayer and self:isa("Door") then
        blipType = kMinimapBlipType.Door
    elseif not isPlayer and self:isa("ResourcePoint") then
        blipType = kMinimapBlipType.ResourcePoint
    elseif not isPlayer and self:isa("TechPoint") then
        blipType = kMinimapBlipType.TechPoint
        -- Don't display PowerPoints unless they are in an unpowered state.
    elseif not isPlayer and self:isa("PowerPoint") then

        if self:GetIsDisabled() then
            blipType = kMinimapBlipType.DestroyedPowerPoint
        elseif self:GetIsBuilt() then
            blipType = kMinimapBlipType.PowerPoint
        elseif self:GetIsSocketed() then
            blipType = kMinimapBlipType.BlueprintPowerPoint
        else
            blipType = kMinimapBlipType.UnsocketedPowerPoint
        end

        blipTeam = self:GetTeamNumber()

    elseif not isPlayer and self:isa("Hallucination") then

        local hallucinatedTechId = self:GetAssignedTechId()

        if hallucinatedTechId == kTechId.Drifter then
            blipType = kMinimapBlipType.Drifter
        elseif hallucinatedTechId == kTechId.Hive then
            blipType = kMinimapBlipType.Hive
        elseif hallucinatedTechId == kTechId.Harvester then
            blipType = kMinimapBlipType.Harvester
        end

        blipTeam = self:GetTeamNumber()

    elseif self.GetMapBlipType then
        blipType = self:GetMapBlipType()
        blipTeam = self:GetTeamNumber()

        -- Everything else that is supported by kMinimapBlipType.
    elseif self:GetIsVisible() then

        local className = self.blipClassName or self:GetClassName()
        className = kBlipClassNameAliases[className] or className

        if rawget( kMinimapBlipType, className ) ~= nil then
            blipType = kMinimapBlipType[className]
        else
            Shared.Message( "Element '"..tostring(className).."' doesn't exist in the kMinimapBlipType enum" )
        end

        blipTeam = HasMixin(self, "Team") and self:GetTeamNumber() or kTeamReadyRoom

    end

    if blipType ~= 0 then
        success = true
    end

    if isPlayer then
        return success, blipType, blipTeam, isAttacked, isParasited
    end

    if self:isa("CommandStation") then

        blipTeam = self:GetTeamNumber()

        if self:GetCommander() ~= nil then
            blipType = kMinimapBlipType.CommandStationOccupied
        else
            blipType = kMinimapBlipType.CommandStation
        end

        return success, blipType, blipTeam, isAttacked, isParasited

    elseif self:isa("Whip") then

        blipTeam = self:GetTeamNumber()

        if self:GetIsMature() then
            blipType = kMinimapBlipType.WhipMature
        else
            blipType = kMinimapBlipType.Whip
        end

        return success, blipType, blipTeam, isAttacked, isParasited

    elseif self:isa("Hive") then

        local maturityLevel = self:GetMaturityFraction()
        local occupied = self:GetCommander() ~= nil
        blipTeam = self:GetTeamNumber()

        if maturityLevel < 0.34 then

            if occupied then
                blipType = kMinimapBlipType.HiveFreshOccupied
            else
                blipType = kMinimapBlipType.HiveFresh
            end

        elseif maturityLevel > 0.65 then

            if occupied then
                blipType = kMinimapBlipType.HiveMatureOccupied
            else
                blipType = kMinimapBlipType.HiveMature
            end

        else

            if occupied then
                blipType = kMinimapBlipType.HiveOccupied
            else
                blipType = kMinimapBlipType.Hive
            end

        end

        return success, blipType, blipTeam, isAttacked, isParasited

    elseif self:isa("ARC") then

        blipTeam = self:GetTeamNumber()

        if self:GetPlayIdleSound() then
            blipType = kMinimapBlipType.ARC
        else
            blipType = kMinimapBlipType.ARCDeployed
        end

        return success, blipType, blipTeam, isAttacked, isParasited

    elseif self:isa("RoboticsFactory") then

        blipTeam = self:GetTeamNumber()

        if self:GetTechId() == kTechId.ARCRoboticsFactory then
            blipType = kMinimapBlipType.ARCRoboticsFactory
        else
            blipType = kMinimapBlipType.RoboticsFactory
        end

        return success, blipType, blipTeam, isAttacked, isParasited

    end

    return success, blipType, blipTeam, isAttacked, isParasited

end

function MapBlipMixin:DestroyBlip()

    local mapBlip = self.mapBlipId and Shared.GetEntity(self.mapBlipId)
    if mapBlip then

        DestroyEntity(mapBlip)
        self.mapBlipId = nil

    end

end

function MapBlipMixin:RemoveFromFogPool()
    for i = 1, #kFogOfWarEntsPool do
        if kFogOfWarEntsPool[i] == self then
            table.remove(kFogOfWarEntsPool, i)
            return
        end
    end
end

function MapBlipMixin:DetachFogEntity()
    local hostId = self:GetId()
    local fogId = kFogOfWarEnts_hostToFog[hostId]
    -- detach FIRST so IsFogEntityDetached() is true and the stash fires
    kFogOfWarEnts_hostToFog[hostId] = nil
    if fogId then
        kFogOfWarEnts_fogToHost[fogId] = nil
        local fogEntity = Shared.GetEntity(fogId)
        if fogEntity then
            fogEntity:SetFogEntMapBlipInfo(false)
        end
    end
end

function MapBlipMixin:OnKill()

    self:DetachFogEntity()
    if not self.GetDestroyMapBlipOnKill or self:GetDestroyMapBlipOnKill() then
        self:DestroyBlip()
        UpdateEntityForTeamBrains(self, true)
    end

end

function MapBlipMixin:OnDestroy()

    if self:isa("FogOfWarEntity") then
        local hostId = kFogOfWarEnts_fogToHost[self:GetId()]
        if hostId then
            kFogOfWarEnts_fogToHost[self:GetId()] = nil
            if kFogOfWarEnts_hostToFog[hostId] == self:GetId() then
                kFogOfWarEnts_hostToFog[hostId] = nil
            end
        end
        self:RemoveFromFogPool()
    else
        self:DetachFogEntity()
    end

    self:DestroyBlip()
    UpdateEntityForTeamBrains(self, true)
end

Event.Hook("UpdateServer", MapBlipMixinOnUpdateServer)
