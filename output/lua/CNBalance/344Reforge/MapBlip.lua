-- ======= Copyright (c) 2003-2011, Unknown Worlds Entertainment, Inc. All rights reserved. =======
--
-- lua/MapBlip.lua
--
-- MapBlips are displayed on player minimaps based on relevancy.
--
-- Created by Brian Cronin (brianc@unknownworlds.com)
--
-- ========= For more information, visit us at http://www.unknownworlds.com =====================

Script.Load("lua/MinimapMappableMixin.lua")

class 'MapBlip' (Entity)

MapBlip.kMapName = "MapBlip"

if Client then
    MapBlip.kFogTransparency = Client.GetOptionFloat("fogofwar_opacity", 0.8)
    MapBlip.kFogGrayness = Client.GetOptionFloat("fogofwar_grayness", 0.75)
    MapBlip.kFogFadeoutEnabled = Client.GetOptionBoolean("fogofwar_fadeout_enabled", true)
end

local networkVars =
{
    -- replace m_origin with a less precise version lacking y
    m_origin = "interpolated position (by 0.2 [2 3 5], by 1000 [0 0 0], by 0.2 [2 3 5])",
    -- replace m_angles with a less precise version lacking roll and pitch (range is 0-2pi, -> 0.1 = 6 bits)
    m_angles = "interpolated angles (by 10 [0], by 0.1 [3], by 10 [0])",
    mapBlipType = "enum kMinimapBlipType",
    mapBlipTeam = string.format("integer (%s to %s)", kTeamInvalid, kSpectatorIndex),
    isInCombat = "boolean",
    isParasited = "boolean",
    ownerEntityId = "entityid",
    isHallucination = "boolean",
    isFogOfWarMapBlip = "boolean",
    active = "boolean",
    fogExpireTime = "time",
    isPlayerBlip = "boolean"
}

function MapBlip:OnCreate()

    Entity.OnCreate(self)
    
    -- Prevent the engine from calling OnSynchronize or OnUpdate for improved performance
    -- since we create a lot of map blips.
    self:SetUpdates(false)
    
    self:SetOrigin(Vector(0,0,0))
    self:SetAngles(Angles(0,0,0))
    self.mapBlipType = kMinimapBlipType.TechPoint
    self.mapBlipTeam = kTeamReadyRoom
    self.ownerEntityId = Entity.invalidId
    self.isInCombat = false
    self.isParasited = false
    self.isFogOfWarMapBlip = false
    self.isPlayerBlip = false
    
    self:UpdateRelevancy()
    self:SetRelevancyDistance(Math.infinity)
    
    if Client then
        InitMixin(self, MinimapMappableMixin)

        self.clientMapBlipTeam = kMinimapBlipTeam.Neutral
        self.nextClientMapBlipTeamUpdate = 0

        if not MapBlip.kCustomMarineColor then
            MapBlip.kCustomMarineColor = GetAdvancedOption("playercolor_m")
        end

        if not MapBlip.kCustomAlienColor then
            MapBlip.kCustomAlienColor = GetAdvancedOption("playercolor_a")
        end

        if not MapBlip.kCustomMapEntityColor then
            MapBlip.kCustomMapEntityColor = GetAdvancedOption("mapelementscolor")
        end

        if not MapBlip.kFriendsHighlightingEnabled then
            MapBlip.kFriendsHighlightingEnabled = GetAdvancedOption("friends")
        end

        MapBlip.kHighlightSameBuildings = GetAdvancedOption("commhighlight")
        MapBlip.kHighlightSameBuildingsColor = GetAdvancedOption("commhighlightcolor")
        self.highlighted = false

    end
    
end


local kExcludedBlipsForFog = set
{
    kMinimapBlipType.Scan,
    kMinimapBlipType.SensorBlip
}
local kMaskRelevantToBothTeam = bit.bor(kRelevantToTeam1, kRelevantToTeam2)
function MapBlip:UpdateRelevancy(owner, isSighted)
    
    PROFILE("MapBlip:UpdateRelevancy")

    local mask = 0

    if isSighted == nil then
        isSighted = self.mapBlipTeam ~= kTeamInvalid and self:GetIsSighted(owner)
    end

    if (self.mapBlipTeam == kTeamInvalid or isSighted) then
        mask = kMaskRelevantToBothTeam
    else
        if (self.mapBlipTeam == kTeam2Index) then
            mask = kRelevantToTeam2
        elseif (self.mapBlipTeam == kTeam1Index) then
            mask = kRelevantToTeam1
        end
    end

    if owner and owner:isa("FogOfWarEntity") then
        mask = 0
        if owner:IsMapBlipVisible() then
            local ownerTeam = owner:GetTeamNumber()
            if ownerTeam ~= kTeam1Index and ownerTeam ~= kTeam2Index then
                -- not yet initialized; fall back to the team SetOwner gave us
                ownerTeam = self.mapBlipTeam
            end
            if ownerTeam == kTeam2Index then
                mask = kRelevantToTeam1
            elseif ownerTeam == kTeam1Index then
                mask = kRelevantToTeam2
            end
        end
    elseif owner and self.lastSetRelevancyMask ~= mask and not kExcludedBlipsForFog[self.mapBlipType] then
        if self.lastSetRelevancyMask == kMaskRelevantToBothTeam then
            -- The ghost takes over where the enemy last saw this blip, i.e. its
            -- state before this update.
            owner:UpdateFogEntity(false, self.prevBlipX, self.prevBlipZ, self.prevBlipYaw)
        else
            owner:UpdateFogEntity(true)
        end
    end

    if self.lastSetRelevancyMask ~= mask then
        self:SetExcludeRelevancyMask( mask )
        self.lastSetRelevancyMask = mask
    end

end

function MapBlip:SetOwner(ownerId, blipType, blipTeam)

    self.ownerEntityId = ownerId
    self.mapBlipType = blipType
    self.mapBlipTeam = blipTeam
    
    self:Update()

end


function MapBlip:GetOwnerEntityId()
    return self.ownerEntityId
end

-- used by bot brains
function MapBlip:GetType()
    return self.mapBlipType
end

-- required by minimapmappable
function MapBlip:GetMapBlipType()
    return self.mapBlipType
end

function MapBlip:GetTeamNumber()
    return self.mapBlipTeam
end

function MapBlip:GetRotation()
    return self:GetAngles().yaw
end

function MapBlip:GetIsActive()
    return self.active
end

function MapBlip:GetIsSighted(owner)

    owner = owner or (self.ownerEntityId ~= Entity.invalidId and Shared.GetEntity(self.ownerEntityId) or nil)
    
    if owner then
    
        if owner.GetTeamNumber and owner:GetTeamNumber() == kTeamReadyRoom and owner:GetAttached() then
            owner = owner:GetAttached()
        end
        
        return HasMixin(owner, "LOS") and owner:GetIsSighted() or false
        
    end
    
    return false
    
end

function MapBlip:GetIsInCombat()
    return self.isInCombat
end

function MapBlip:GetIsParasited()
    return self.isParasited
end

-- Called (server side) when a mapblips owner has changed its map-blip dependent state
local math_atan2 = math.atan2
local blipSetAngle = Angles(0, 0, 0) -- prevents GC trashing
local blipSetOrigin = Vector(0, 0, 0) -- prevents GC trashing

local kRotationExcludedFogBlipTypes =
{
    [kMinimapBlipType.PowerPoint] = true,
    [kMinimapBlipType.DestroyedPowerPoint] = true,
    [kMinimapBlipType.BlueprintPowerPoint] = true,
    [kMinimapBlipType.UnsocketedPowerPoint] = true,
    [kMinimapBlipType.Hive] = true,
    [kMinimapBlipType.HiveOccupied] = true,
    [kMinimapBlipType.HiveFresh] = true,
    [kMinimapBlipType.HiveFreshOccupied] = true,
    [kMinimapBlipType.HiveMature] = true,
    [kMinimapBlipType.HiveMatureOccupied] = true,
}

function MapBlip:Update(owner)
    PROFILE("MapBlip:Update")

    if not (owner and owner:GetId() == self.ownerEntityId) then
        owner = self.ownerEntityId and Shared.GetEntity(self.ownerEntityId)
    end

    if owner then
        local now = Shared.GetTime()
        if self.blipStateTime ~= now then
            self.prevBlipX, self.prevBlipZ, self.prevBlipYaw = self.blipX, self.blipZ, self.blipYaw
            self.blipStateTime = now
        end

        -- Anything that has those can potentially move
        local isPlayer = owner:isa("Player")
        local fowardNormal = owner:GetCoords().zAxis

        -- Pooled fog blips change type, so a non-rotating type must reset the yaw.
        local isExcludedFogType = self.isFogOfWarMapBlip and kRotationExcludedFogBlipTypes[owner.blipType]

        if isPlayer or not (owner:isa("PowerPoint") or owner:isa("Hive") or isExcludedFogType) then
            blipSetAngle.yaw = math_atan2(fowardNormal.x, fowardNormal.z)
        else
            blipSetAngle.yaw = 0
        end
        self:SetAngles(blipSetAngle)
        self.blipYaw = blipSetAngle.yaw

        local origin
        if owner.GetPositionForMinimap then
            origin = owner:GetPositionForMinimap()
        else
            origin = owner:GetOrigin()
        end
        
        if origin then
        
            -- always use zero y-origin (for now, if you want to use it for long-range hivesight, add it back
            blipSetOrigin.x = origin.x
            blipSetOrigin.y = 0
            blipSetOrigin.z = origin.z
            self:SetOrigin(blipSetOrigin)
            self.blipX = blipSetOrigin.x
            self.blipZ = blipSetOrigin.z
            
            self:UpdateRelevancy(owner)

            if HasMixin(owner, "MapBlip") then
            
                local success, blipType, blipTeam, isInCombat, isParasited = owner:GetMapBlipInfo()

                self.mapBlipType = blipType
                self.mapBlipTeam = blipTeam
                self.isInCombat = isInCombat    
                self.isParasited = isParasited
                
            end 
            
            if isPlayer then
                self.clientIndex = owner:GetClientIndex()
                self.isSteamFriend = nil
            end 

            self.isHallucination = owner.isHallucination == true or owner:isa("Hallucination")

            if self.isFogOfWarMapBlip then
                self.active = owner.isActive
            else
                self.active = GetIsUnitActive(owner)
            end

        end
        
    end
    
end

function MapBlip:GetIsValid()

    local entity = Shared.GetEntity(self:GetOwnerEntityId())
    if entity == nil then
        return false
    end
    
    if entity.GetIsBlipValid then
        return entity:GetIsBlipValid()
    end
    
    return true
    
end

-- Converts a kMinimapBlipTeam enum type to a regular team index.
local function MinimapTeamToTeam(mmTeam)
    if mmTeam <= 3 or mmTeam >= 10 then
        return kTeamInvalid
    end
    
    return (mmTeam % 2 == 0) and kTeam2Index or kTeam1Index
end

if Client then

    local marineBlipTypes = set
    {
        kMinimapBlipType.Marine,
        kMinimapBlipType.JetpackMarine,
        kMinimapBlipType.Exo
    }

    local alienBlipTypes = set
    {
        kMinimapBlipType.Skulk,
        kMinimapBlipType.Gorge,
        kMinimapBlipType.Lerk,
        kMinimapBlipType.Fade,
        kMinimapBlipType.Onos
    }

    local mapBlipTypes = set
    {
        kMinimapBlipType.TechPoint,
        kMinimapBlipType.ResourcePoint
    }

    local friendTeams = set
    {
        kMinimapBlipTeam.FriendMarine,
        kMinimapBlipTeam.FriendAlien
    }
    
    local kFastMoverTypes = {}
    kFastMoverTypes[kMinimapBlipType.Drifter] = true
    kFastMoverTypes[kMinimapBlipType.MAC]     = true

    -- Same colors as the commander's ammo bars (GUIUnitStatus kAmmoBarColors).
    local kDefaultWeaponColors =
    {
        [kPlayerStatus.Rifle] = Color(0, 1, 1, 1),
        [kPlayerStatus.Shotgun] = Color(0, 1, 0, 1),
        [kPlayerStatus.Flamethrower] = Color(1, 1, 0, 1),
        [kPlayerStatus.GrenadeLauncher] = Color(1, 0, 1, 1),
        [kPlayerStatus.HeavyMachineGun] = Color(0.9, 0, 0, 1),
        [kPlayerStatus.LightMachineGun] = Color(0, 1, 1, 1),
        [kPlayerStatus.SubMachineGun] = Color(0, 1, 1, 1),
        [kPlayerStatus.Cannon] = Color(1, 0.5, 0, 1),
        [kPlayerStatus.Pistol] = Color(0, 0, 1, 1),
        [kPlayerStatus.Revolver] = Color(0, 0, 1, 1),
        [kPlayerStatus.Axe] = Color(1, 1, 1, 1),
        [kPlayerStatus.Knife] = Color(1, 1, 1, 1),
        [kPlayerStatus.Welder] = Color(1, 1, 1, 1),
    }

    -- Exos are left out: a modular exo has no single weapon to color by.
    local weaponBlipTypes = set
    {
        kMinimapBlipType.Marine,
        kMinimapBlipType.JetpackMarine
    }

    local kWeaponBlipRefreshInterval = 0.25
    local nextWeaponBlipRefresh = 0
    local weaponBlipMode -- nil until first use so GetMapBlipColor's ~= 0 test triggers the lazy read
    local weaponBlipColors = {}

    function MapBlip.UpdateWeaponBlipMode()

        weaponBlipMode = GetAdvancedOption("weaponblips")
        nextWeaponBlipRefresh = 0

    end

    local function GetWeaponBlipColor(ownerId, minimap, player)

        if not weaponBlipMode then
            MapBlip.UpdateWeaponBlipMode()
        end

        if weaponBlipMode == 0 or weaponBlipMode == 1 and minimap.comMode ~= GUIMinimapFrame.kModeBig then
            return nil
        end

        if not (minimap.spectating or player and player:GetTeamNumber() == kTeam1Index) then
            return nil
        end

        local now = Shared.GetTime()
        if now >= nextWeaponBlipRefresh then

            nextWeaponBlipRefresh = now + kWeaponBlipRefreshInterval
            for playerId in pairs(weaponBlipColors) do
                weaponBlipColors[playerId] = nil
            end
            for _, info in ientitylist(Shared.GetEntitiesWithClassname("PlayerInfoEntity")) do
                weaponBlipColors[info.playerId] = kDefaultWeaponColors[info.status]
            end

        end

        return weaponBlipColors[ownerId]

    end

    function MapBlip:GetMapBlipColor(minimap, item)

        local player = Client.GetLocalPlayer()
        local color = self.currentMapBlipColor or Color()
        local blipTeam = self:GetMapBlipTeam(minimap)
        local teamVisible = self.OnSameMinimapBlipTeam(minimap.playerTeam, blipTeam) or minimap.spectating

        self.highlighted = false
        if marineBlipTypes[self.mapBlipType] then

            color = weaponBlipMode ~= 0 and weaponBlipTypes[self.mapBlipType] and GetWeaponBlipColor(self.ownerEntityId, minimap, player) or MapBlip.kCustomMarineColor

        elseif alienBlipTypes[self.mapBlipType] and not (teamVisible and self.isHallucination) then

            color = MapBlip.kCustomAlienColor

        elseif mapBlipTypes[self.mapBlipType] then

            color = MapBlip.kCustomMapEntityColor

        elseif MapBlip.kHighlightSameBuildings and
                player and player:GetIsCommander() and
                player:GetGhostModelTechId() and
                EnumToString(kTechId, player:GetGhostModelTechId()) == EnumToString(kMinimapBlipType, self.mapBlipType) then

                color = MapBlip.kHighlightSameBuildingsColor
            self.highlighted = true
        end

        if MapBlip.kFriendsHighlightingEnabled and friendTeams[blipTeam] then
            local hue, sat, val = RGBToHSV(color)
            sat = sat * .5
            color = HSVToRGB(hue, sat, val)
        end

        if self.isFogOfWarMapBlip then

            if not self.currentFogBlipColor then
                self.preFogColor = Color(color)
            end

            local baseColor = self.preFogColor or color

            -- perceptual luminance
            local grayColor = 0.299 * baseColor.r + 0.587 * baseColor.g + 0.114 * baseColor.b
            local factor = MapBlip.kFogGrayness

            local fogColor = self.currentFogBlipColor or Color()
            fogColor.r = baseColor.r * (1 - factor) + grayColor * factor
            fogColor.g = baseColor.g * (1 - factor) + grayColor * factor
            fogColor.b = baseColor.b * (1 - factor) + grayColor * factor
            fogColor.a = baseColor.a

            self.currentFogBlipColor = fogColor
            -- fresh object: the minimap item only re-applies a color that compares unequal
            color = Color(fogColor)

            -- Unbuilt blips are way darker by default, reduce further
            local inactiveReductionFactor = 0.8
            local alphaFactor = MapBlip.kFogTransparency * (self.active and 1 or inactiveReductionFactor)

            if MapBlip.kFogFadeoutEnabled and self.fogExpireTime and self.fogExpireTime > 0 then
                local timeLeft = self.fogExpireTime - Shared.GetTime()
                if timeLeft < kFogPlayerBlipFadeTime then
                    alphaFactor = alphaFactor * Clamp(timeLeft / kFogPlayerBlipFadeTime, 0, 1)
                end
            end

            color.a = fogColor.a * alphaFactor

            local viewerTeam = MinimapTeamToTeam(minimap.playerTeam)
            local clientTeam = Client.GetLocalClientTeamNumber()
            local isClientInPlayingTeams = clientTeam == kTeam1Index or clientTeam == kTeam2Index

            if not isClientInPlayingTeams or not (viewerTeam == kMarineTeamType or viewerTeam == kAlienTeamType) then
                color.a = 0
            end

        end

        return color
    end

    -- only update the mapblips team on the client every X ms to decrease costs of update routine
    -- At least make sure to only run this once every frame per mapblip
    -- Todo: Increase interval further?
    MapBlip.kClientBlipTeamUpdateInterval = 0.010
    function MapBlip:UpdateMapBlipTeam(minimap)
        local now = Shared.GetTime()
        if now < self.nextClientMapBlipTeamUpdate then --likely
            return
        end

        local playerTeam = MinimapTeamToTeam(minimap:GetPlayerTeam())
        local blipTeamNumber = self:GetTeamNumber()
        local isEmbryo = (self:GetType() == kMinimapBlipType.Embryo)
        local isEnemy = (blipTeamNumber == GetEnemyTeamNumber(playerTeam))
        local friendshipSecret = isEmbryo and isEnemy

        -- Allow enemies to see friends on the other team.  Used to be a bug, now it's a feature. :)
        if self.isSteamFriend == nil and self.clientIndex and self.clientIndex > 0 then

            local steamId = GetSteamIdForClientIndex(self.clientIndex)
            if steamId then
                self.isSteamFriend = Client.GetIsSteamFriend(steamId) -- expensive
            end

        end

        -- Don't give the enemy privileged information!
        local showAsFriend = not friendshipSecret and self.isSteamFriend

        local blipTeam = kMinimapBlipTeam.Neutral
        if not self:GetIsActive() then

            if blipTeamNumber == kMarineTeamType then
                blipTeam = kMinimapBlipTeam.InactiveMarine
            elseif blipTeamNumber== kAlienTeamType then
                blipTeam = kMinimapBlipTeam.InactiveAlien
            end

        elseif showAsFriend then

            if blipTeamNumber == kMarineTeamType then
                blipTeam = kMinimapBlipTeam.FriendMarine
            elseif blipTeamNumber== kAlienTeamType then
                blipTeam = kMinimapBlipTeam.FriendAlien
            end

        else

            if blipTeamNumber == kMarineTeamType then
                blipTeam = kMinimapBlipTeam.Marine
            elseif blipTeamNumber== kAlienTeamType then
                blipTeam = kMinimapBlipTeam.Alien
            end

        end

        self.clientMapBlipTeam = blipTeam
        self.nextClientMapBlipTeamUpdate = now + MapBlip.kClientBlipTeamUpdateInterval
    end

    function MapBlip:GetMapBlipTeam(minimap)
        --PROFILE("MapBlip:GetMapBlipTeam")

        self:UpdateMapBlipTeam(minimap)

        return self.clientMapBlipTeam
    end
     
    function MapBlip:InitActivityDefaults()
        -- default; these usually don't move, and if they move they move slowly. They may be attacked though, and then they
        -- need to animate at a higher rate
        self.combatActivity = kMinimapActivity.Medium
        self.movingActivity = kMinimapActivity.Low
        self.defaultActivity = kMinimapActivity.Static
        
        local isFastMover = kFastMoverTypes[self.mapBlipType]
        
        if isFastMover then
            self.defaultActivity = kMinimapActivity.Low
            self.movingActivity = kMinimapActivity.Medium
        end
        
    end

    function MapBlip:UpdateMinimapActivity(minimap, item)
        PROFILE("MapBlip:UpdateMinimapActivity")

        if self.combatActivity == nil then
            self:InitActivityDefaults()
        end

        local blipType = self:GetMapBlipType()
        local blipTeam = self:GetMapBlipTeam(minimap) -- the blipTeam can change if power changes
        if blipType ~= item.blipType or blipTeam ~= item.blipTeam then
            item.resetMinimapItem = true
        end

        local origin = self:GetOrigin()
        local isMoving = item.prevOrigin ~= origin
        item.prevOrigin = origin

        if self.isFogOfWarMapBlip then
            local fogFading = MapBlip.kFogFadeoutEnabled and self.fogExpireTime and self.fogExpireTime > 0
                    and (self.fogExpireTime - Shared.GetTime()) < kFogPlayerBlipFadeTime
            return fogFading and kMinimapActivity.High or kMinimapActivity.Static
        end

        return self.isInCombat and self.combatActivity or
                isMoving and self.movingActivity or
                self.defaultActivity
    end
    
    local blipRotation = Vector(0,0,0)
    function MapBlip:UpdateMinimapItemHook(minimap, item)
        PROFILE("MapBlip:UpdateMinimapItemHook")

        local rotation = self:GetRotation()
        if rotation ~= item.prevRotation then
            item.prevRotation = rotation
            blipRotation.z = rotation
            item:SetRotation(blipRotation)
        end

        local blipTeam = self:GetMapBlipTeam(minimap)
        local blipColor = item.blipColor
        
        if self.OnSameMinimapBlipTeam(minimap.playerTeam, blipTeam) or minimap.spectating then

            self:UpdateHook(minimap, item)
            
            if self.isHallucination then
                blipColor = kHallucinationColor
            elseif self.isInCombat then
                if self.MinimapBlipTeamIsActive(blipTeam) then

                    if self.highlighted then
                        local percentage = (math.cos(Shared.GetTime() * 10) + 1) * 0.5
                        blipColor = LerpColor(kRed, MapBlip.kHighlightSameBuildingsColor, percentage)
                    else
                        blipColor = self.PulseRed(1.0)
                    end

                else
                    blipColor = self.PulseDarkRed(blipColor)
                end
            end  
        end
        self.currentMapBlipColor = blipColor

    end
    
    function MapBlip:UpdateHook(minimap, item)
        -- empty; allow players to decorate with their names
    end

end -- Client
Shared.LinkClassToMap("MapBlip", MapBlip.kMapName, networkVars)

class 'PlayerMapBlip' (MapBlip)

PlayerMapBlip.kMapName = "PlayerMapBlip"

local playerNetworkVars =
{
    clientIndex = "entityid",
}

if Client then
      function PlayerMapBlip:InitActivityDefaults()
        self.isInCombatActivity = kMinimapActivity.Medium
        self.movingActivity = kMinimapActivity.Medium
        self.defaultActivity = kMinimapActivity.Medium
      end
 
    -- the local player has a special marker; do not show his mapblip 
    function PlayerMapBlip:UpdateMinimapActivity(minimap, item)
        if self.clientIndex == minimap.clientIndex then
            return nil
        end
        return MapBlip.UpdateMinimapActivity(self, minimap, item)
    end
    
    -- players can show their names on the minimap
    function PlayerMapBlip:UpdateHook(minimap, item)
        PROFILE("PlayerMapBlip:UpdateHook")

        minimap:DrawMinimapName(item, self:GetMapBlipTeam(minimap), self.clientIndex, self.isParasited)
    end

end
Shared.LinkClassToMap("PlayerMapBlip", PlayerMapBlip.kMapName, playerNetworkVars)

-- Todo: Eachscan should have it's own animation
class 'ScanMapBlip' (MapBlip)
ScanMapBlip.kMapName = "ScanMapBlip"
if Client then

    function ScanMapBlip:UpdateMinimapActivity()
        return kMinimapActivity.High
    end

    -- Update color, scale and position for animation
    local _blipPos = Vector(0,0,0) -- Avoid GC
    function ScanMapBlip:UpdateMinimapItemHook(minimap, item)
        PROFILE("ScanMapBlip:UpdateMinimapItemHook")

        if not item:GetIsVisible() then return end

        MapBlip.UpdateMinimapItemHook(self, minimap, item)

        local size = minimap.scanSize
        local color = minimap.scanColor
        item:SetSize(size)
        item:SetColor(color)

        -- adjust position
        local origin = self:GetOrigin()
        local xPos, yPos = minimap:PlotToMap(origin.x, origin.z)
        _blipPos.x = xPos - size.x * 0.5
        _blipPos.y = yPos - size.y * 0.5
        item:SetPosition(_blipPos)
    end

end
Shared.LinkClassToMap("ScanMapBlip", ScanMapBlip.kMapName, {})
