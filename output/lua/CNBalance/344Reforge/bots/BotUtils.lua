------------------------------------------
--  Collection of useful, bot-specific utility functions
------------------------------------------

-- Build 344 never had the vent-link layer, and the file that Script.Loads it is this one, pinned to the
-- 344 body by CNBalanceReforge - so nothing pulls BotVentLinks in any more and the ported pathing below would
-- call into a nil global. Loading the vanilla build 345 file is safe: at load time it only defines
-- functions and locals, and every engine call inside it sits behind kHasBotVentPathing.
Script.Load("lua/bots/BotVentLinks.lua")

function SendResearchingChatMessage(bot, com, researchTechId)
    local researchTime = LookupTechData(researchTechId, kTechDataResearchTimeKey, 0)
    if researchTime and researchTime > 0 then

        local messageStr

        -- Biomass research starts out as three generic ones (each hive), then gets translated to it's 1-12 versions...
        if kBiomassResearchTechIds[researchTechId] then
            local team = com:GetTeam()
            local biomassResearchLevel = team and team:GetInProgressBiomassLevel() or GetResearchingBiomassLevel()
            if biomassResearchLevel <= 12 then
                messageStr = string.format("BOT_RESEARCH_START_BIOMASS_%s", ToString(biomassResearchLevel) or "NONAME")
            else
                -- We are already at 12 biomass, but want to research biomass at an existing hive for backup
                --messageStr = string.format("BOT_RESEARCH_START_BIOMASS_EXTRA")
            end
        else
            messageStr = string.format("BOT_RESEARCH_START_%s", string.upper(EnumToString(kTechId, researchTechId) or "NONAME"))
        end

        if messageStr then
            bot:SendTeamMessage(messageStr, 0.5, true, true)
        end
    end
end

function NotifyAlienBotCommanderOfTunnelDeath(tunnel)

    for _, comBot in ipairs(gCommanderBots) do
        if comBot.team == kTeam2Index and comBot.brain ~= nil then
            comBot.brain:SetTunnelDeathTime(tunnel)
        end
    end

end

function NotifyAlienBotCommanderOfStructureDeath(structure)

    if HasMixin(structure, "Team") and
            structure:GetTeamNumber() == kTeam2Index and
            structure.GetLocationName and
            not structure:isa("Player") then

        local structureLocationName = structure:GetLocationName()

        for _, comBot in ipairs(gCommanderBots) do
            if comBot.team == kTeam2Index and comBot.brain ~= nil and comBot.brain.timesLastStructureDeathByLocation and structureLocationName ~= "" then
                comBot.brain.timesLastStructureDeathByLocation[structureLocationName] = Shared.GetTime()
            end
        end

    end

end

-- Gets the "to-be" biomass level, including the currently researching biomass levels
function GetResearchingBiomassLevel()

    local totalBiomassLevel = 0
    local allHives = GetEntitiesForTeam("Hive", kTeam2Index)
    for _, hive in ipairs(allHives) do

        if hive:GetIsAlive() and hive:GetIsBuilt() then

            totalBiomassLevel = totalBiomassLevel + hive:GetBioMassLevel()

            local hiveResearchId = hive:GetResearchingId()
            if hiveResearchId and kBiomassResearchTechIds[hiveResearchId] then
                totalBiomassLevel = totalBiomassLevel + 1
            end

        end

    end

    return totalBiomassLevel

end

local kExploreTargetClassNameList =
{
    "TechPoint",
    "PowerPoint",
    "ResourcePoint"
}
function GetBotCanSeeExploreTarget(bot, targetPos)

    local botPlayer = bot:GetPlayer()
    if not botPlayer then return false end
    if not HasMixin(botPlayer, "CameraHolder") then return false end

    local traceStartPos = botPlayer:GetEyePos()

    local trace = Shared.TraceRay(traceStartPos, targetPos, CollisionRep.Default, PhysicsMask.ExploreTargets, EntityFilterAllButIsaList(kExploreTargetClassNameList))
    return trace.entity ~= nil

end

function GetBotWalkDistance(botPlayerOrPos, targetEntOrPos, targetLocationHint, botLocationHint)
    PROFILE("GetBotWalkDistance")

    local botLocationName
    local botPos

    if botPlayerOrPos:isa("Vector") then -- This can fail inside tunnels
        botLocationName = botLocationHint
        if not botLocationName then
            local posLocation = GetLocationForPoint(botPlayerOrPos)
            botLocationName = posLocation and posLocation:GetName() or nil
        end
        botPos = botPlayerOrPos
    elseif botPlayerOrPos:isa("ScriptActor") then
        botLocationName = botPlayerOrPos:GetLocationName()
        botPos = botPlayerOrPos:GetOrigin()
    else
        assert(false, "targetEntOrPos must be a Vector or ScriptActor!")
    end

    local targetPos
    local targetLocationName

    if targetEntOrPos:isa("Vector") then -- This can fail inside tunnels
        targetLocationName = targetLocationHint
        targetPos = targetEntOrPos
    elseif targetEntOrPos:isa("ScriptActor") then
        --McG: Note: if entity (i.e. player) is in _some_ vents, they won't be in a location. depends on the map
        targetLocationName = targetEntOrPos:GetLocationName()
        targetPos = targetEntOrPos:GetOrigin()
    elseif targetEntOrPos:isa("Entity") then
        targetLocationName = targetLocationHint
        targetPos = targetEntOrPos:GetOrigin()
    else
        assert(false, "targetEntOrPos must be a Vector, Entity, or ScriptActor!")
    end

    if not targetLocationName then
    --Determine the target's location if it is not provided by ScriptActor or explicit hint
        local posLocation = GetLocationForPoint(targetPos)
        targetLocationName = posLocation and posLocation:GetName() or nil
    end

    if  not botLocationName or botLocationName == "" or
        not targetLocationName or targetLocationName == "" then
        return botPos:GetDistance(targetPos)
    end

    -- Same location name, so gateway distance shouldn't apply
    if botLocationName == targetLocationName then
        return botPos:GetDistance(targetPos)
    end

    local gatewayDistTable = GetLocationGraph():GetGatewayDistance(botLocationName, targetLocationName)
    -- Build 345 added this guard to the same call: with an unbuilt location graph there is no gateway
    -- entry for the two locations and the engine returns nil, so indexing it threw on every call.
    -- Straight-line distance is the fallback this function already uses above when the graph cannot help.
    if gatewayDistTable == nil then
        return botPos:GetDistance(targetPos)
    end

    local gatewayDistance = gatewayDistTable.distance
    local enterGatePos = gatewayDistTable.enterGatePos -- the gateway pos on the starting location we used
    local exitGatePos = gatewayDistTable.exitGatePos -- the gateway pos on the end location we used

    -- Calculate distance using gateway distance, and two linear distances for bot->enter gateway, and exit gateway->targetEntPos
    local enterDist = (enterGatePos - botPos):GetLength()
    local exitDist = (targetPos - exitGatePos):GetLength()

    return enterDist + gatewayDistance + exitDist

end

function GetBotLocationHint(player)
    local locationName = player:GetLocationName()
    if locationName == "" then
        return nil
    end
    return locationName
end

function GetTunnelForPos(point)

    local tunnelEntities = GetEntitiesWithinRange("Tunnel", point, 40)
    if #tunnelEntities > 0 and tunnelEntities[1] then
        return tunnelEntities[1]
    else
        return nil
    end
end

------------------------------------------
--
------------------------------------------
function GetBestAimPoint( target )

    if target.GetEngagementPoint then

        return target:GetEngagementPoint()

    elseif HasMixin( target, "Model" ) then

        local min, max = target:GetModelExtents()
        local o = target:GetOrigin()
        return (min+max)*0.5 + o - Vector(0, 0.2, 0)

    else

        return target:GetOrigin()

    end

end

--BOT-FIXME This does not take orientation of target into account, thus why Marines interacting with Robo (weld) is so problematic!
function GetDistanceToTouch( fromEntOrPos, target, botLocationHint )
    PROFILE("GetDistanceToTouch")

    local entSize = 0

    if HasMixin(target, "Extents") then
        entSize = target:GetExtents():GetLengthXZ()
    end

    local targetPos = target:GetOrigin()

    if HasMixin( target, "Target" ) then
        targetPos = target:GetEngagementPoint()
    end
    
    return math.max( 0.0, GetBotWalkDistance(fromEntOrPos, target, nil, botLocationHint) - entSize )

end

------------------------------------------
--
------------------------------------------
function GetNearestFiltered(from, ents, isValidFunc)
    PROFILE("GetNearestFiltered")

    local bestDist, bestEnt

    for _, ent in ipairs(ents) do

        if isValidFunc == nil or isValidFunc(ent) then

            local dist = GetDistanceToTouch( from, ent )
            if bestDist == nil or dist < bestDist then
                bestDist = dist
                bestEnt = ent
            end

        end

    end

    return bestDist, bestEnt

end

function GetMaxEnt(ents, valueFunc)

    local maxEnt, maxValue
    for _, ent in ipairs(ents) do
        local value = valueFunc(ent)
        if maxValue == nil or value > maxValue then
            maxEnt = ent
            maxValue = value
        end
    end

    return maxValue, maxEnt
end

function FilterTableEntries(ents, filterFunc)

    local result = {}
    for _, entry in ipairs(ents) do
        if filterFunc(entry) then
            table.insert(result, entry)
        end
    end
    
    return result
    
end

function GetMaxTableEntry(table, valueFunc)

    local maxEntry, maxValue
    for _, entry in ipairs(table) do
        local value = valueFunc(entry)
        if value == nil then
            -- skip this
        elseif maxValue == nil or value > maxValue then
            maxEntry = entry
            maxValue = value
        end
    end

    return maxValue, maxEntry
end

function GetMinTableEntry(table, valueFunc)

    local minEntry, minValue
    for _, entry in ipairs(table) do
        local value = valueFunc(entry)
        if value == nil then
            -- skip this
        elseif minValue == nil or value < minValue then
            minEntry = entry
            minValue = value
        end
    end

    return minValue, minEntry
end

------------------------------------------
--
------------------------------------------
function GetMinDistToEntities( fromEnt, toEnts )

    local minDist
    local fromPos = fromEnt:GetOrigin()

    for _, toEnt in ipairs(toEnts) do

        local dist = toEnt:GetOrigin():GetDistance( fromPos )
        if minDist == nil or dist < minDist then
            minDist = dist
        end

    end

    return minDist

end

------------------------------------------
--  Build 345's vent-aware pathing layer, ported onto the 344 body.
--
--  The 344 body asks the engine for a path with Pathing.GetPathPoints and gets one geometric answer: it
--  cannot be told which hull to use or which team's structures are walkable, and it reports nothing back
--  about the path it returned, so a bot that has to climb into a vent has no way to know it is climbing,
--  no way to know a structure is walling it off, and no way to stop trying a climb that never works.
--  Everything below is build 345's lua/bots/BotUtils.lua, kept line for line so that a body upgrade stays
--  a diff instead of a rewrite, with one addition: kHasBotVentPathing.
--
--  The pinned layer has to run on an engine that may not have these calls, so the whole family is gated on
--  the API being there. With the gate false, GetOptimalMoveDirection leaves the path info nil, every reader
--  of it bails out, and the bot moves exactly as it does today.
------------------------------------------

-- One flag for the entire vent face: the per-team and per-agent path queries, the per-point info array
-- they fill, the vent-link table, the climb suspension calls, and the bit ops needed to read the info back.
-- Missing any of them leaves the info array nil, and nothing downstream can find a vent, a climb or a
-- blocker on a path it never got per-point data for.
-- The four vent-link entry points are part of the test because Script.Load of a file the engine does not
-- have only prints "Unable to load" and returns (core/lua/ModLoader.lua), so on an engine that predates
-- BotVentLinks.lua the gate is the only thing keeping BotMotion:UpdateVentClimbWatch from calling a nil
-- global every tick. It is read after the Script.Load at the top of this file, which is where those
-- globals would have come from.
kHasBotVentPathing = Pathing ~= nil
        and Pathing.GetPathPointsForTeam ~= nil
        and Pathing.GetPathPointsForAgent ~= nil
        and Pathing.GetPathPointsForAgentEx ~= nil
        and Pathing.GetClosestPointForAgent ~= nil
        and Pathing.GetIsFlagSetForAgent ~= nil
        and Pathing.GetVentLinks ~= nil
        and Pathing.SuspendVentLinkClimb ~= nil
        and Pathing.RestoreVentLinkClimbs ~= nil
        and Pathing.Agent_Small ~= nil
        and Pathing.PathInfo_AreaMask ~= nil
        and Pathing.PathInfo_LinkUp ~= nil
        and Pathing.PolyArea_Vent ~= nil
        and Pathing.PolyArea_StructureTeam1 ~= nil
        and Pathing.PolyArea_StructureTeam2 ~= nil
        and Pathing.PolyFlag_Vent ~= nil
        and PathInfoArray ~= nil
        and bit ~= nil and bit.band ~= nil
        and BotVentLinks_GetPathClimbs ~= nil
        and BotVentLinks_GetPathIsAvoided ~= nil
        and BotVentLinks_ReportFailure ~= nil
        and BotVentLinks_ReportSuccess ~= nil
        and BotVentLinks_Reset ~= nil

-- Said once per load and nowhere else: whether the vent face below is live depends on the engine the body
-- runs on, and every symptom of it being dead is a bot that ignores ducts without complaining.
Log("CNBalance: bot vent pathing %s on this engine", kHasBotVentPathing and "available" or "NOT available")

-- older engines have no per-agent pathing
local kHasAgentPathing = Pathing ~= nil and Pathing.GetPathPointsForAgent ~= nil
        and Pathing.GetClosestPointForAgent ~= nil

local kSmallAgentClasses = { Skulk = true, Lerk = true, Fade = true }

function GetBotPathingAgent(player)
    if not kHasAgentPathing then
        return 0
    end
    if player and kSmallAgentClasses[player:GetClassName()] then
        return Pathing.Agent_Small
    end
    return Pathing.Agent_Default
end

function BotPathing_GetPathPointInfo(info, index)
    if info and index >= 1 and index <= info:GetSize() then
        return info:Get(index - 1)
    end
end

-- The point lies in a vent poly of the path's own corridor, unlike a box query
-- around it, which also finds vents stacked over or under the path.
function BotPathing_GetIsVentInfo(info)
    return info ~= nil and bit.band(info, Pathing.PathInfo_AreaMask) == Pathing.PolyArea_Vent
end

local scratchPathInfo
local kFadeDefaultEndTolerance = 1.5

local function GetHasClimbUp(info)
    for i = 0, info:GetSize() - 1 do
        if bit.band(info:Get(i), Pathing.PathInfo_LinkUp) ~= 0 then
            return true
        end
    end
    return false
end

-- infoOut (a PathInfoArray, optional) gets Pathing.PathInfo_* per point. A bot on a
-- team keeps its own structures as holes and paths through the other team's only
-- where they wall the way off.
function BotPathing_GetPathPoints(player, from, to, pointsOut, infoOut)
    -- Not build 345: the 344 request has no team, no hull and no info out, and that is
    -- what the bot layer needs to keep doing when the engine cannot answer anything more.
    if not kHasBotVentPathing then
        return Pathing.GetPathPoints(from, to, pointsOut)
    end
    local team = player and HasMixin(player, "Team") and player:GetTeamNumber()
    if team == kTeam1Index or team == kTeam2Index then
        if not infoOut then
            scratchPathInfo = scratchPathInfo or PathInfoArray()
            infoOut = scratchPathInfo
        end
        local agent = GetBotPathingAgent(player)
        local reachable = Pathing.GetPathPointsForTeam(agent, team, from, to, pointsOut, infoOut)
        -- A fade can't climb the wall up to a raised vent mouth, so it walks the default
        -- mesh instead unless it is already inside the vent network. So does a lerk or fade
        -- whose path takes a climb BotVentLinks has it avoid.
        if agent == Pathing.Agent_Small and #pointsOut > 0 and not BotPathing_GetIsVent(player, from)
                and ((player:isa("Fade") and GetHasClimbUp(infoOut)) or BotVentLinks_GetPathIsAvoided(player, pointsOut, infoOut)) then
            -- A goal inside a vent snaps to the floor below on the default mesh and still
            -- reports reachable, so the default path must end where the small one did.
            local smallEnd = pointsOut[#pointsOut]
            if Pathing.GetPathPointsForTeam(Pathing.Agent_Default, team, from, to, pointsOut, infoOut)
                    and #pointsOut > 0 and (pointsOut[#pointsOut] - smallEnd):GetLength() < kFadeDefaultEndTolerance then
                return true
            end
            reachable = Pathing.GetPathPointsForTeam(agent, team, from, to, pointsOut, infoOut)
        end
        return reachable
    end
    if infoOut then
        return Pathing.GetPathPointsForAgentEx(GetBotPathingAgent(player), from, to, pointsOut, infoOut)
    end
    if kHasAgentPathing then
        return Pathing.GetPathPointsForAgent(GetBotPathingAgent(player), from, to, pointsOut)
    end
    return Pathing.GetPathPoints(from, to, pointsOut)
end

local kPathBlockerRange = 4.0 -- past the largest obstacle radius (hive, 2.35 m) plus the path point lift

local function GetPathPointArea(info, index)
    local pointInfo = BotPathing_GetPathPointInfo(info, index)
    return pointInfo and bit.band(pointInfo, Pathing.PathInfo_AreaMask)
end

-- The enemy structure the path crosses within maxDist of the player. A path that ends
-- inside the structure is heading for it, not blocked by it. Blueprints don't count:
-- they vanish as an enemy comes close.
function BotPathing_FindPathBlocker(player, points, info, firstIndex, maxDist)
    local team = player:GetTeamNumber()
    local enemyTeam = GetEnemyTeamNumber(team)
    local area = team == kTeam1Index and Pathing.PolyArea_StructureTeam2 or Pathing.PolyArea_StructureTeam1
    local origin = player:GetOrigin()
    local numPoints = #points
    for i = firstIndex, numPoints do
        local point = points[i]
        if point:GetDistance(origin) > maxDist then
            return nil
        end
        if GetPathPointArea(info, i) == area then
            local exit = i + 1
            while exit <= numPoints and GetPathPointArea(info, exit) == area do
                exit = exit + 1
            end
            if exit > numPoints then
                return nil
            end
            local nearest, nearestDist
            for _, ent in ipairs(GetEntitiesWithMixinWithinRange("Obstacle", point, kPathBlockerRange)) do
                if HasMixin(ent, "Team") and ent:GetTeamNumber() == enemyTeam and HasMixin(ent, "Live") and ent:GetIsAlive() then
                    local dist = (ent:GetOrigin() - point):GetLengthXZ()
                    if not nearest or dist < nearestDist then
                        nearest, nearestDist = ent, dist
                    end
                end
            end
            return nearest
        end
    end
end

-- A structure walling off the bot's path outranks any target that isn't a player.
function GetPathBlockerAttackMemory(bot, player, bestMem)
    local blocker = bot:GetMotion():GetPathBlocker(player)
    if not blocker then
        return bestMem
    end
    local bestEnt = bestMem and Shared.GetEntity(bestMem.entId)
    if bestEnt and bestEnt:isa("Player") then
        return bestMem
    end
    return GetTeamBrain(player:GetTeamNumber()):GetMemoryOfEntity(blocker:GetId()) or bestMem
end

function BotPathing_GetClosestPoint(player, pos)
    if kHasBotVentPathing and kHasAgentPathing then
        return Pathing.GetClosestPointForAgent(GetBotPathingAgent(player), pos)
    end
    return Pathing.GetClosestPoint(pos)
end

local kHasVentFlag = kHasBotVentPathing and kHasAgentPathing and Pathing.GetIsFlagSetForAgent ~= nil
        and Pathing.PolyFlag_Vent ~= nil
local kVentQueryExtents = Vector(0.6, 0.6, 0.6)

function BotPathing_GetIsVent(player, pos)
    return kHasVentFlag and pos ~= nil
            and Pathing.GetIsFlagSetForAgent(GetBotPathingAgent(player), pos, kVentQueryExtents, Pathing.PolyFlag_Vent) == true
end

local kOffMeshHeight = 1.0
local kOffMeshTraceLift = Vector(0, 0.3, 0)

-- A target in a vent under a floor snaps up to that floor, and the path there still reports reachable.
function BotPathing_GetIsBehindFloor(player, pos)
    local ground = BotPathing_GetClosestPoint(player, pos)
    if not ground or ground.y - pos.y < kOffMeshHeight then
        return false
    end
    local trace = Shared.TraceRay(pos + kOffMeshTraceLift, ground + kOffMeshTraceLift, CollisionRep.Move, PhysicsMask.Movement, EntityFilterAll())
    return trace.fraction < 1
end

------------------------------------------
--
------------------------------------------
local kDistCheckTimeIntervall = 3
function GetMinPathDistToEntities(fromEnt, toEnts)
    PROFILE("GetMinPathDistToEntities")

    local minDist
    local fromPos = fromEnt:GetOrigin()
    local fromEntId = fromEnt:GetId()
    local now = Shared.GetTime()

    if not fromEnt._pathDistances then
        fromEnt._pathDistances = {}
    end

    for i = 1, #toEnts do
        local toEnt = toEnts[i]
        local toEntId = toEnt:GetId()
        local dist = 0

        if not toEnt._pathDistances then
            toEnt._pathDistances = {}
        end

        if fromEnt._pathDistances[toEntId] and fromEnt._pathDistances[toEntId].validTill > now then
            --Log("Using cached fromEnt")
            dist = fromEnt._pathDistances[toEntId].dist
        elseif toEnt._pathDistances[fromEntId] and toEnt._pathDistances[fromEntId].validTill > now then
            --Log("Using cached toEnt")
            dist = toEnt._pathDistances[fromEntId].dist
        else
            --Log("Not using cache")
            -- Expensive !!!
            local path = PointArray()
            Pathing.GetPathPoints(fromPos, toEnt:GetOrigin(), path)
            dist = GetPointDistance(path)
            local distObj =  {
                dist = dist,
                validTill = now + kDistCheckTimeIntervall
            }
            fromEnt._pathDistances[toEntId] = distObj
            toEnt._pathDistances[fromEntId] = distObj
        end

        if not minDist or dist < minDist then
            minDist = dist
        end

    end

    return minDist

end


function FilterArray(ents, keepFunc)

    local out = {}
    for _, ent in ipairs(ents) do
        if keepFunc(ent) then
            table.insert(out, ent)
        end
    end
    return out

end

function GetPotentialTargetEntities(player)
    
    local origin = player:GetOrigin()
    local range = 20
    local teamNumber = GetEnemyTeamNumber(player:GetTeamNumber())
    
    local function filterFunction(entity)    
        return HasMixin(entity, "Team") and HasMixin(entity, "LOS") and HasMixin(entity, "Live")  and 
               entity:GetTeamNumber() == teamNumber and entity:GetIsSighted() and entity:GetIsAlive()     
    end
    return Shared.GetEntitiesWithTagInRange("class:ScriptActor", origin, range, filterFunction)
    
end

---@return TeamBrain.Memory[]
function GetTeamMemories(teamNum)

    local team = GetGamerules():GetTeam(teamNum)
    assert(team)
    assert(team.brain)
    return team.brain:GetMemories()

end

---@return TeamBrain
function GetTeamBrain(teamNum)

    local team = GetGamerules():GetTeam(teamNum)
    assert(team)
    return team:GetTeamBrain()

end

-- TEMP(Salads): AI - debug info for old entity id bug
local kDebugLastEntityClass = {}
local kDebugDefaultEntClass = "None"

function GetLastEntityClass(entId)
    return kDebugLastEntityClass[entId] or kDebugDefaultEntClass
end

function UpdateEntityForTeamBrains(entity, destroy)
    
    if not entity then return end
    local entId = entity:GetId()
    if destroy then
        GetTeamBrain(kTeam1Index):DeleteKnownEntity(entId)
        GetTeamBrain(kTeam2Index):DeleteKnownEntity(entId)
        kDebugLastEntityClass[entId] = kDebugDefaultEntClass
        return
    end

    -- Not in the build 344 body: added here because MapBlip.lua and MapBlipMixin.lua are deliberately running from
    -- lua/CNBalance/344Reforge/ so that fog of war survives the pin, and that code feeds every fog ghost it spawns to
    -- this function (FogOfWarEntity initialises the MapBlip mixin on itself). Build 344 has no fog, so without the
    -- test a ghost lands in the team brain's known entities, and a stashed one reports blipType
    -- kMinimapBlipType.CommandStation with team -1 (FogOfWarEntity:SetFogEntMapBlipInfo) while being a ScriptActor
    -- with no LiveMixin - every consumer that then calls :GetIsAlive() on the memory entity errors, Bishop's
    -- aliencom/AComActions_OffensiveTunnel.lua:195 once per tick. This is build 345's own line, verbatim.
    if not HasMixin(entity, "MapBlip") or entity:isa("FogOfWarEntity") then return end

    local teamNum = HasMixin(entity, "Team") and entity:GetTeamNumber() or kTeamInvalid
    local isMapEntity = entity:GetIsMapEntity()
    if not (isMapEntity or teamNum == kTeam1Index or teamNum == kTeam2Index) then return end

    if isMapEntity then
        GetTeamBrain(kTeam1Index):AddKnownEntity(entId)
        GetTeamBrain(kTeam2Index):AddKnownEntity(entId)
        kDebugLastEntityClass[entId] = entity:GetClassName()
    else
        local entTeamIndex = entity:GetTeamNumber()
        local enemyTeamIndex = GetEnemyTeamNumber(entTeamIndex)

        -- Entities should be known to their own team under any condition.
        GetTeamBrain(entTeamIndex):AddKnownEntity(entId)
        kDebugLastEntityClass[entId] = entity:GetClassName()

        local shouldEnemyTeamKnow =
            (HasMixin(entity, "LOS") and entity:GetIsSighted()) or
            (HasMixin(entity, "ParasiteAble") and entity:GetIsParasited())

        if shouldEnemyTeamKnow then
            GetTeamBrain(enemyTeamIndex):AddKnownEntity(entId)
        else
            GetTeamBrain(enemyTeamIndex):RemoveKnownEntity(entId)
        end
    end

end

------------------------------------------
--  This is expensive.
--  It would be nice to piggy back off of LOSMixin, but that is delayed and also does not remember WHO can see what.
--  -- Fixed some bad logic.  Now, we simply look to see if the trace point is further away than the target, and if so,
--  It's a hit.  Previous logic seemed to assume that if the target itself wasn't hit (caused by the EngagementPoint not
--  being inside a collision solid -- the skulk for example moves around a lot) then it magically wasn't there anymore.
------------------------------------------
function GetBotCanSeeTarget(attacker, target)

    local p0 = attacker:GetEyePos()
    local p1 = target:GetEngagementPoint()
    local bias = 1.5 * 1.5 -- allow trace entity to be this far off and still say close enough

    local trace = Shared.TraceCapsule( p0, p1, 0.15, 0,
            CollisionRep.Damage, PhysicsMask.Bullets,
            EntityFilterTwo(attacker, attacker:GetActiveWeapon()) )
    --return trace.entity == target
    return trace.fraction == 1 or
            (trace.entity == target) or
            (trace.entity and trace.entity.GetTeamNumber and target.GetTeamNumber and (trace.entity:GetTeamNumber() == target:GetTeamNumber())) or
            ((trace.endPoint - p1):GetLengthSquared() <= bias)

end

function IsAimingAt(attacker, target)

    local toTarget = GetNormalizedVector(target:GetEngagementPoint() - attacker:GetEyePos())
    return toTarget:DotProduct(attacker:GetViewCoords().zAxis) > 0.99

end

------------------------------------------
--
------------------------------------------
function FilterTable( dict, keepFunc )
    local out = {}
    for _,val in ipairs(dict) do
        if keepFunc(val) then
            table.insert(out, val)
        end
    end
    return out
end

------------------------------------------
--
------------------------------------------
function GetNumEntitiesOfType( className, teamNumber )
    local ents = GetEntitiesForTeam( className, teamNumber )
    return #ents
end

------------------------------------------
--
------------------------------------------
function GetAvailableTechPoints()

    local tps = {}
    for _,tp in ientitylist(Shared.GetEntitiesWithClassname("TechPoint")) do

        if not tp:GetAttached() then
            table.insert( tps, tp )
        end

    end

    return tps

end

function GetAvailableResourcePoints()

    local rps = {}
    for _,rp in ientitylist(Shared.GetEntitiesWithClassname("ResourcePoint")) do

        if not rp:GetAttached() then
            table.insert( rps, rp )
        end

    end

    return rps

end

function GetServerContainsBots()

    local hasBots = false
    local players = Shared.GetEntitiesWithClassname("Player")
    for p = 0, players:GetSize() - 1 do
    
		local player = players:GetEntityAtIndex(p)
        local ownerClient = player and Server.GetOwner(player)
        if ownerClient and ownerClient:GetIsVirtual() then
        
            hasBots = true
            break
            
        end
        
    end
    
    return hasBots
    
end


--Read ahead 'steps' and compare the slope backwards, return avg-slope (+ is UP, - is DOWN)
function GetPathSlope(pathPoints, activeIdx, steps, startOrgY)
    assert(pathPoints)
    assert(activeIdx)
    assert(steps)

    if steps + activeIdx > #pathPoints then
    --auto-clamp so we don't need to deal with nil
    --BUT, in this scenario, it means our return is not that useful
        steps = #pathPoints
    end

    local heightSlopeSum = startOrgY
    local tick = 1
    local lookAheadDelta = {}
    for i = activeIdx, #pathPoints do

        --account for pathable spaces always being above world origin
        heightSlopeSum = (pathPoints[i].y < startOrgY) and 
            heightSlopeSum - pathPoints[i].y or 
            heightSlopeSum + pathPoints[i].y

        table.insert(lookAheadDelta, pathPoints[i].y)

        tick = tick + 1
        if tick >= steps then
            break
        end
    end

    return heightSlopeSum, table.mean(lookAheadDelta)
end

function GetPathHeightMean( pathPoints, activeIdx, steps )
    assert(pathPoints)
    assert(activeIdx)
    assert(steps)

    if steps + activeIdx > #pathPoints then
    --auto-clamp so we don't need to deal with nil
    --BUT, in this scenario, it means our return is not that useful
        steps = #pathPoints
    end

    local heightSlopeSum = startOrgY
    local tick = 1
    local lookAheadDelta = {}
    for i = activeIdx, #pathPoints do
        table.insert(lookAheadDelta, pathPoints[i].y)

        tick = tick + 1
        if tick >= steps then
            break
        end
    end
    
    return table.mean(lookAheadDelta)
end


local kBotPlayerFovLookup =   --values defined in BalanceMisc.lua
{
    ["Marine"] = kDefaultFov,
    ["JetpackMarine"] = kDefaultFov,
    ["Exo"] = kExoFov,
    ["Skulk"] = kSkulkFov,
    ["Gorge"] = kGorgeFov,
    ["Lerk"] = kLerkFov,
    ["Fade"] = kFadeFov,
    ["Onos"] = kOnosFov
}

--defined as global because this is useful for all Bot-types
function GetClassDefaultFov(entClass)
    if not kBotPlayerFovLookup[entClass] then
        return kDefaultFov
    end
    return kBotPlayerFovLookup[entClass]
end



function GetIsActiveHuman(player, maxAFKTime)
    return not player:GetIsVirtual() and player:GetIsAlive() and player.GetAFKTime ~= nil and player:GetAFKTime() < maxAFKTime
end

-------------------------------------------------------------------------------
--  DEV / DEBUG Tools
--
--

if Server then

function GetIsBotDebugCommandAllowed(client)
    return client == nil    -- console command from server
        or Shared.GetCheatsEnabled()
        or Shared.GetDevMode()
        or client:GetIsLocalClient()    -- the client that started the listen server
end

Event.Hook("Console_bot_setupdev", function()

    Shared.ConsoleCommand("tests 1")
    Shared.ConsoleCommand("cheats 1")
    Shared.ConsoleCommand("autobuild")

end)

end

--
-------------------------------------------------------------------------------