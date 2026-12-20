-- ======= Copyright (c) 2003-2013, Unknown Worlds Entertainment, Inc. All rights reserved. =======
--
-- Created by Steven An (steve@unknownworlds.com)
--
-- This class takes high-level motion-intents as input (ie. "I want to move here" or "I want to go in this direction")
-- and translates them into controller-inputs, ie. mouse direction and button presses.
--
-- ==============================================================================================

------------------------------------------
--  Provides an interface for higher level logic to specify desired motion.
--  The actual bot classes use this to compute move.move, move.yaw/pitch. Also, jump.
------------------------------------------

---@class BotMotion
BotMotion = nil

class "BotMotion"

function BotMotion:Initialize(player, bot)

    self.currMoveDir = Vector(0,0,0)
    self.currViewDir = Vector(1,0,0)
    self.lastMovedPos = player:GetOrigin()
    self.lastGroundHeight = nil
    self.netStuckPos = nil
    self.netStuckSince = nil
    self.netStuckRegenTime = nil

    self.currPathPoints = nil
    self.currPathPointsIt = 1
    self.unstuckUntil = 0
    self.nextMoveUpdate = 0
    self.bot = bot
    self.ignoreStuck = false
    self.snapViewTarget = false

end

function BotMotion:SetIgnoreStuck(ignore)
    self.ignoreStuck = ignore

    -- Clear stuck vars
    self.unstuckUntil = 0
    self.lastStuckPos = nil
    self.lastStuckTime = nil
end

function BotMotion:ComputeLongTermTarget(player)

    local kTargetOffset = 1

    if self.desiredMoveDirection ~= nil then

        local toPoint = player:GetOrigin() + self.desiredMoveDirection * kTargetOffset
        return toPoint

    elseif self.desiredMoveTarget ~= nil then

        return self.desiredMoveTarget

    else

        return nil

    end
end

local function GetNearestPowerPoint(origin)

    local nearest
    local nearestDistance = 0

    for _, ent in ientitylist(Shared.GetEntitiesWithClassname("PowerPoint")) do

        local distance = (ent:GetOrigin() - origin):GetLengthSquared()
        if nearest == nil or distance < nearestDistance then

            nearest = ent
            nearestDistance = distance

        end

    end

    return nearest

end

-- ==============================================================================================
--  Build 345's vent and path-info consumption, ported onto the 344 body.
--
--  Everything in this section reads self.currPathInfo, the per-point Pathing.PathInfo_* array that
--  GetOptimalMoveDirection only asks for when BotUtils' kHasBotVentPathing says the engine can answer
--  it. On an engine that cannot, currPathInfo stays nil, every block below bails on its first test and
--  the motion is exactly the build 344 one. The consumers are internal to this file: the pinned brains
--  are build 344 bodies and never ask for a vent, a climb or a path blocker, so GetPathBlocker is here
--  for the path regen below and for the day the brain layer is upgraded, not because anything calls it.
-- ==============================================================================================

local kVentLookahead = 5.0 -- must reach past minDistOpti plus one path point, or ventAhead flickers on each re-pick
local kLerkVentWalkMaxRise = 0.5 -- higher vent entrances are only reachable by flying up to them
local kLerkVentSettleTime = 1.0 -- walked past the lip before the first flap
local kLerkDropMinFall = 1.5
local kLerkDropReach = 3.0
local kLerkDropTime = 2.5
local kFadeVentMaxRise = 1.0 -- a higher vent mouth needs blink to get up to it
local kFadeVentBlinkRange = 6.0
local kFadeVentBlinkEnergy = 40 -- blink start plus about a second of it
local kFadeVentBlinkTime = 3.0 -- getting in takes under a second
local kFadeVentBlinkRetry = 8.0
local kFadeDuctBlinkEnergy = 60 -- leaves a blink to get away with
local kFadeDuctBlinkMinRun = 4.0
local kFadeDuctBlinkMaxRun = 8.0
local kFadeDuctBlinkStop = 1.5 -- let go this far before the end of the run
local kNoClimbs = {}
local kPathPointHeight = 0.9 -- the engine lifts every path point this far above the mesh
local kSkulkClimbReach = 1.5
local kSkulkClimbMinRise = 0.5
local kSkulkClimbTopClearance = 0.5 -- the path mean includes the floor below, which leaves a climbing skulk under the top

-- Climbing a wall, the next path point sits straight overhead and its horizontal
-- part is noise; steering by that slides the bot along the wall and off it.
local function GetPathMoveDir(pathPoints, from, fullPath, fullPathIt)
    local dir = pathPoints[1] - from
    if dir.y - kPathPointHeight > 0.3 and dir:GetLengthXZ() < 0.3 then
        for _, points in ipairs({ pathPoints, fullPath }) do
            for i = (points == fullPath and fullPathIt or 2), #points do
                local ahead = points[i] - from
                if ahead:GetLengthXZ() >= 0.5 then
                    return Vector(ahead.x, dir.y, ahead.z):GetUnit()
                end
            end
        end
    end

    local unitDir = dir:GetUnit()
    if unitDir:GetLength() >= 0.9 then
        return unitDir
    end

    for _, points in ipairs({ pathPoints, fullPath }) do
        for i = (points == fullPath and fullPathIt or 2), #points do
            local ahead = points[i] - from
            if ahead:GetLength() >= 0.5 then
                return ahead:GetUnit()
            end
        end
    end

    return unitDir
end

function BotMotion:GetPathPointInfo(index)
    return BotPathing_GetPathPointInfo(self.currPathPoints and self.currPathInfo, index)
end

local kPathBlockerLookahead = 6.0
local kPathBlockerKeepRange = 10.0

-- Enemy structure the current path runs through just ahead, if the way is walled off.
-- Kept while it stands near the bot: once the bot turns to attack it, the path ends
-- inside it and no longer reads as blocked.
function BotMotion:GetPathBlocker(player)
    local blocker = self.currPathPoints and self.currPathInfo
            and BotPathing_FindPathBlocker(player, self.currPathPoints, self.currPathInfo, self.currPathPointsIt, kPathBlockerLookahead)
    if blocker then
        self.pathBlockerId = blocker:GetId()
        return blocker
    end
    local kept = self.pathBlockerId and Shared.GetEntity(self.pathBlockerId)
    if kept and HasMixin(kept, "Obstacle") and HasMixin(kept, "Live") and kept:GetIsAlive()
            and kept:GetTeamNumber() == GetEnemyTeamNumber(player:GetTeamNumber())
            and kept:GetOrigin():GetDistance(player:GetOrigin()) <= kPathBlockerKeepRange then
        return kept
    end
    self.pathBlockerId = nil
end

-- Floor height at the top of the climb ahead: the highest path point still within
-- reach of the wall the bot is on, if it rises faster than it runs (stairs and
-- ramps don't count). Nil otherwise.
function BotMotion:GetClimbTop(currentPos)
    if self.currPathPoints == nil then
        return nil
    end

    local top, topRun
    for i = self.currPathPointsIt, #self.currPathPoints do
        local point = self.currPathPoints[i]
        local run = (point - currentPos):GetLengthXZ()
        if run > kSkulkClimbReach then
            break
        end
        if not top or point.y > top then
            top, topRun = point.y, run
        end
    end

    if top and top - kPathPointHeight - currentPos.y > topRun then
        return top - kPathPointHeight
    end
end

-- Floor position at the bottom of the drop the path takes within reach, or nil.
function BotMotion:GetDropAhead(currentPos)
    if self.currPathPoints == nil then
        return nil
    end
    local high, low
    for i = self.currPathPointsIt, #self.currPathPoints do
        local point = self.currPathPoints[i]
        if (point - currentPos):GetLengthXZ() > kLerkDropReach then
            break
        end
        if not high or point.y > high then
            high = point.y
        end
        if high - point.y >= kLerkDropMinFall and (not low or point.y < low.y) then
            low = point
        end
    end
    if low then
        return Vector(low.x, low.y - kPathPointHeight, low.z)
    end
end

-- Where a fade blinks to get into a raised vent mouth of its path: into the duct when the line
-- there is clear, else up beside the wall to mouth height. false at a mouth without the energy.
function BotMotion:GetFadeVentBlinkAim(player, currentPos)
    for _, climb in ipairs(self.ventClimbs or kNoClimbs) do
        if climb.inward and (climb.mouth - currentPos):GetLengthXZ() < kFadeVentBlinkRange
                and (climb.mouth.y - currentPos.y > kFadeVentMaxRise or self.fadeVentBlinkLink == climb.link) then
            local now = Shared.GetTime()
            if self.fadeVentBlinkLink ~= climb.link then
                if player:GetEnergy() < kFadeVentBlinkEnergy then
                    return false
                end
                self.fadeVentBlinkLink = climb.link
                self.fadeVentBlinkSince = now
            end
            -- A try that does not get in stops, so the stuck steering gets its turn, then goes again.
            local held = now - self.fadeVentBlinkSince
            if held > kFadeVentBlinkRetry then
                self.fadeVentBlinkSince = now
            elseif held > kFadeVentBlinkTime then
                return false
            end
            -- Feet low: a crouched fade only just fits a duct.
            local inside = climb.mouth + climb.inward * 0.8 + Vector(0, 0.1, 0)
            local trace = Shared.TraceRay(currentPos + Vector(0, 0.1, 0), inside, CollisionRep.Move, PhysicsMask.AllButPCs, EntityFilterAll())
            if trace.fraction > 0.95 then
                return inside
            end
            return climb.mouth - climb.inward + Vector(0, 0.8, 0)
        end
    end
    self.fadeVentBlinkLink = nil
end

-- A point down the straight, level duct run ahead of a fade to blink at, or nil when the run is short.
function BotMotion:GetFadeDuctBlinkAim(player, currentPos)
    local blinking = player:GetIsBlinking()
    if not self.currPathPoints or (not blinking and player:GetEnergy() < kFadeDuctBlinkEnergy) then
        return nil
    end
    local first = self.currPathPointsIt
    local last
    for i = first, #self.currPathPoints do
        local point = self.currPathPoints[i]
        local info = self:GetPathPointInfo(i)
        if (point - currentPos):GetLengthXZ() > kFadeDuctBlinkMaxRun or not info or not BotPathing_GetIsVentInfo(info)
                or math.abs(point.y - kPathPointHeight - currentPos.y) > 0.3 then
            break
        end
        last = i
    end
    local minRun = blinking and kFadeDuctBlinkStop or kFadeDuctBlinkMinRun
    local from = currentPos + Vector(0, 0.3, 0)
    -- The whole run, else half of it: a bend hides the far end.
    for try = 1, last and 2 or 0 do
        local point = self.currPathPoints[try == 1 and last or math.floor((first + last) / 2)]
        local aim = Vector(point.x, point.y - kPathPointHeight + 0.1, point.z)
        if (aim - currentPos):GetLengthXZ() < minRun then
            return nil
        end
        if Shared.TraceRay(from, aim + Vector(0, 0.2, 0), CollisionRep.Move, PhysicsMask.AllButPCs, EntityFilterAll()).fraction >= 1 then
            return aim
        end
    end
end

-- Find the index of the next "major" path point in our current path.
-- Used to determine lookahead and querying small sub-sections of the pathing for move directions.
function BotMotion:ComputeNextPathPointIndex(from, index, collapseDist)
    if self.currPathPoints == nil or #self.currPathPoints == 0 then
        return index
    end

    -- Increase iterator forward for each points of the path below X meters
    local total = 0
    local len = #self.currPathPoints
    local last = from

    while index < len and self.currPathPoints[index]:GetDistance(last) + total < collapseDist do
        total = total + last:GetDistanceTo(self.currPathPoints[index])
        last = self.currPathPoints[index]
        index = index + 1
    end

    return index
end

function BotMotion:ComputePathHeightMean(groundPoint, index, dist)
    if self.currPathPoints == nil or #self.currPathPoints == 0 then
        return groundPoint.y
    end

    local heights = { groundPoint.y }

    local nextIndex = self:ComputeNextPathPointIndex(groundPoint, index, dist)
    for i = index, nextIndex do
        table.insert(heights, self.currPathPoints[i].y)
    end

    return table.mean(heights)
end

------------------------------------------
--  Expensive pathing call
------------------------------------------
function BotMotion:GetOptimalMoveDirection(from, to, player)
    PROFILE("BotMotion:GetOptimalMoveDirection")

    local minDistOpti = 4 -- Distance below which the next point in the path is removed.
    local newMoveDir, reachable

    if self.currPathPoints == nil or self.forcePathRegen or from:GetDistanceTo(to) < minDistOpti then

        -- Generate a full path to follow (expensive)
        self.currPathPoints = PointArray()
        -- Ask for the per-point info only when the engine answers for it. Leaving this nil is what
        -- switches the whole vent face off: every reader in this file tests it first.
        self.currPathInfo = kHasBotVentPathing and PathInfoArray() or nil
        self.currPathPointsIt = 1
        self.forcePathRegen = nil
        reachable = BotPathing_GetPathPoints(player, from, to, self.currPathPoints, self.currPathInfo)
        if reachable and #self.currPathPoints > 0 then
            newMoveDir = GetPathMoveDir(self.currPathPoints, from)
        end

    else

        -- Follow the path we have generated earlier: It is much much faster to compute a
        -- direction using a small portion of the path, and reliable since it gaves us the
        -- real direction to use (regardless of any displacement, pos we could be in)
        if self.currPathPoints and #self.currPathPoints > 0 then
            -- Increase iterator forward for each points of the path below X meters
            self.currPathPointsIt = self:ComputeNextPathPointIndex(from, self.currPathPointsIt, minDistOpti)

            if self.currPathPointsIt == #self.currPathPoints then
                self.currPathPoints = nil
            else
                -- Compute reliable direction using previously generated path
                local pathPoints = PointArray()
                reachable = BotPathing_GetPathPoints(player, from, self.currPathPoints[self.currPathPointsIt], pathPoints)
                if reachable and #pathPoints > 0 then
                    newMoveDir = GetPathMoveDir(pathPoints, from, self.currPathPoints, self.currPathPointsIt)
                end
            end
        end
    end

    local travelDistanceSuqared = (to - from):GetLengthSquared()
    if not newMoveDir and travelDistanceSuqared > 100 then -- first fallback

        local pathPoints = PointArray()
        local nearestResNode = GetNearest(to, "ResourcePoint")
        if nearestResNode then
            reachable = BotPathing_GetPathPoints(player, from, nearestResNode:GetOrigin(), pathPoints)
            if reachable and #pathPoints > 0 then
                newMoveDir = (pathPoints[1] - from):GetUnit()
            end
        end

    end

    if not newMoveDir and travelDistanceSuqared > 100 then -- second fallback

        local pathPoints = PointArray()
        local nearestPower = GetNearestPowerPoint(to)
        if nearestPower then
            reachable = BotPathing_GetPathPoints(player, from, nearestPower:GetOrigin(), pathPoints)
            if reachable and #pathPoints > 0 then
                newMoveDir = (pathPoints[1] - from):GetUnit()
            end
        end

    end

    if not newMoveDir then -- third fallback
        newMoveDir = (to - from):GetUnit()
    end

    self.currMoveDir = newMoveDir
end

------------------------------------------
--
------------------------------------------
local maxDistOffPath = 0.65
local minDistToUnstuck = 3.0
local timeToBeStuck = 60.0
local kNetStuckMinDistance = 3.0
local kNetStuckPathRegenTime = 15.0
local kNetStuckKillTime = 45.0
local kMaxRotateSpeed = 1.0
local kTooFastRotateSpeed = 0.7 --- target whipped past very fast
local kSlowRotateSpeed = 0.5 -- target is too high

local kAimStateToRotateSpeeds =
{
    [kAimDebuffState.None] = kMaxRotateSpeed,
    [kAimDebuffState.TooFast] = kTooFastRotateSpeed,
    [kAimDebuffState.UpHigh] = kSlowRotateSpeed,
}

function BotMotion:GetRotateSpeed()

    if not self.bot then return kMaxRotateSpeed end -- Hallucinations do not have a bot set. (They don't have one)
    if not self.bot.aim then return kMaxRotateSpeed end

    local aimTurnRate = self.bot.aim:GetAimTurnRateModifier()
    local aimDebuffState = self.bot.aim:GetAimDebuffState()

    return aimTurnRate * kAimStateToRotateSpeeds[aimDebuffState]

end

local kVentClimbTimeout = 8.0 -- a working climb takes at most 5 s
local kVentClimbGrace = 3.0 -- leaving and coming back within this is the same attempt
local kVentClimbMinRise = 0.6
local kVentClimbRange = 2.5
local kVentClimbNeighbourRange = 3.0
local kVentClimbBailTime = 1.0
local kWallPinTime = 4.0
local kWallPinRange = 0.75
local kWallPinFloorRange = 6.0

-- A skulk held on a wall gets no help from the stock stuck recovery, and its path start snaps
-- onto a ledge or duct above it, so the path is only rebuilt once it is back on the floor. A
-- climb watch has its own, later bail.
function BotMotion:UpdateWallPin(player, currentPos, now, trying)
    if not player:isa("Skulk") then
        return
    end
    if not player:GetIsWallWalking() then
        if player:GetIsOnGround() then
            self.lastFloorPos = currentPos
            if self.wallPinBailed then
                self.wallPinBailed = nil
                self.forcePathRegen = true
            end
        end
        self.wallPinSince = nil
    elseif not trying or self.ventClimbWatch or not self.wallPinSince
            or (currentPos - self.wallPinPos):GetLength() > kWallPinRange then
        self.wallPinPos = currentPos
        self.wallPinSince = now
    elseif now - self.wallPinSince > kWallPinTime then
        if self.lastFloorPos and (currentPos - self.lastFloorPos):GetLengthXZ() < kWallPinFloorRange then
            self.ventClimbBailUntil = now + kVentClimbBailTime
            self.ventClimbBailTo = self.lastFloorPos
            self.wallPinBailed = true
        end
        self.wallPinSince = now
    end
end

-- Reports a vent climb of the bot's path it has stayed at too long without getting into the
-- mouth. Time only counts while the bot is trying to move and not fighting.
function BotMotion:UpdateVentClimbWatch(player, currentPos, now, trying)
    if self.ventClimbsPath ~= self.currPathPoints then
        self.ventClimbsPath = self.currPathPoints
        self.ventClimbs = self.currPathPoints and BotVentLinks_GetPathClimbs(self.currPathPoints, self.currPathInfo)
    end

    local watch = self.ventClimbWatch
    if self.ventClimbs then
        for _, climb in ipairs(self.ventClimbs) do
            if climb.mouth.y - currentPos.y > kVentClimbMinRise
                    and (climb.mouth - currentPos):GetLengthXZ() < kVentClimbRange then
                if not watch or watch.link ~= climb.link then
                    -- The path flips between mouths that sit side by side; that is one attempt.
                    local sameSpot = watch and (watch.mouth - climb.mouth):GetLength() < kVentClimbNeighbourRange
                    watch = { link = climb.link, mouth = climb.mouth, floor = climb.floor, inward = climb.inward,
                        time = sameSpot and watch.time or 0, seen = now }
                    self.ventClimbWatch = watch
                end
                break
            end
        end
    end
    if not watch then
        return
    end

    -- The path drops its climb whenever the bot hangs on the wall, so the watch goes by the
    -- mouth it started at. A skulk hanging on the wall beside the mouth is as close to it as
    -- one inside, so the bot must be past the mouth point as well.
    local toMouth = watch.mouth - currentPos
    local run = toMouth:GetLengthXZ()
    if run < 1.0 and math.abs(toMouth.y) < 0.5 and (not watch.inward or watch.inward:DotProduct(toMouth) < 0) then
        BotVentLinks_ReportSuccess(watch.link)
        self.ventClimbWatch = nil
        self.ventClimbBailUntil = nil
    elseif run < kVentClimbRange and trying
            and (not watch.failed or currentPos.y - watch.floor.y > kVentClimbMinRise) then
        watch.time = watch.time + math.min(now - watch.seen, 0.5)
        watch.seen = now
        if watch.time > kVentClimbTimeout then
            -- The watch stays for a bot still up the wall: at mouth height it would not start a new one.
            BotVentLinks_ReportFailure(player, watch.link)
            watch.time = 0
            watch.failed = true
            self.forcePathRegen = true
            if player:isa("Skulk") then
                self.ventClimbBailUntil = now + kVentClimbBailTime
                self.ventClimbBailTo = watch.floor
            end
        end
    elseif now - watch.seen > kVentClimbGrace then
        self.ventClimbWatch = nil
    end
end

function BotMotion:GetCurPathLook(eyePos)
    local lookDir = self.currMoveDir
    local lookDistance = 4
    if self.desiredViewTarget then
        lookDir = (self.desiredViewTarget - eyePos):GetUnit()
    end
    if self.desiredViewTarget and (self.desiredViewTarget - eyePos):GetLength() < lookDistance then     --FIXME/REVIEW: If no actions are taken...why perform this check at all?
        -- leave it
    elseif self.currPathPoints ~= nil then
        local iter = self.currPathPointsIt + 1
        while iter < #self.currPathPoints
                and self.currPathPoints[iter]:GetDistanceTo(eyePos) < lookDistance
        do
            iter = iter + 1
        end
        if iter < #self.currPathPoints then
            lookDir = (self.currPathPoints[iter] - eyePos):GetUnit()
        end
    end
    return lookDir
end

-- Bishop's rate limited traces (lua/bishop/BishopUtility.lua). Re-implemented rather than called through
-- Bishop.utility so the pinned layer stays load-order independent - this file is Script.Load'ed by the bot
-- system long before every bishop entry point that pulls BishopUtility in, and bishop can be switched off.
-- They share bishop's cache field and keys (entity.bishopCache["trace"], the same four members and the same
-- kPlayerBrainTickFrametime window), so a bot is still traced once per tick with bishop running on top of
-- this file instead of twice.
local kTraceDown = Vector(0, -20, 0)

local function GetCachedTraceTable(player)
    if not player.bishopCache then
        player.bishopCache = {}
    end
    if not player.bishopCache.trace then
        player.bishopCache.trace = {}
    end
    return player.bishopCache.trace
end

local function GetGroundTrace(player, origin)
    local time = Shared.GetTime()
    local traceData = GetCachedTraceTable(player)
    if not traceData.groundTraceTime or time >= traceData.groundTraceTime then
        traceData.groundTraceTime = time + kPlayerBrainTickFrametime
        traceData.groundTrace = Shared.TraceRay(origin, origin + kTraceDown, CollisionRep.Default,
            PhysicsMask.AllButPCsAndRagdolls, EntityFilterAll())
    end
    return traceData.groundTrace
end

local function GetTargetTrace(player, origin, target)
    local time = Shared.GetTime()
    local traceData = GetCachedTraceTable(player)
    if not traceData.tgtTraceTime or time >= traceData.tgtTraceTime then
        traceData.tgtTraceTime = time + kPlayerBrainTickFrametime
        traceData.tgtTrace = Shared.TraceRay(origin, target, CollisionRep.Default,
            PhysicsMask.AllButPCsAndRagdolls, EntityFilterAll())
    end
    return traceData.tgtTrace
end

function BotMotion:OnGenerateMove(player)
    PROFILE("BotMotion:OnGenerateMove")
    
    if not player:GetIsAlive() then
        Log("WARNING: Bot GenerateMove called while player[%s] is dead!", player:GetId())
    end

    local currentPos = player:GetOrigin()
    local viewCoords = player:GetViewCoords()
    local onGround = player.GetIsOnGround and player:GetIsOnGround()
    local eyePos = player:GetEyePos()
    local isSneaking = (player.GetCrouching and player:GetCrouching() and player:isa("Marine")) or (player:isa("Skulk") and player.movementModiferState)
    local isGroundMover = player:isa("Marine") or player:isa("Exo") or player:isa("Onos") or player:isa("Gorge")
    local isInCombat = (player.GetIsInCombat and player:GetIsInCombat())
    local doJump = false
    local groundPoint = Pathing.GetClosestPoint(currentPos)
    local isStuck = false

    local delta = currentPos - self.lastMovedPos
    local distToTarget = 100
    local now = Shared.GetTime()

    -- Pathing.GetClosestPoint can return the wrong point for flying units on maps with vertical geometry
    -- (The Neck on ns2_veil, the stairs up to Launch Control on ns2_descent), and every height decision
    -- below is measured off it. For fliers, trace down to the real ground and take the nearest pathing
    -- point to that instead. Bishop's fix.
    if not isGroundMover then
        local groundTrace = GetGroundTrace(player, currentPos)
        if groundTrace and groundTrace.fraction < 1 then
            groundPoint = Pathing.GetClosestPoint(groundTrace.endPoint)
        end
    end

    ------------------------------------------
    --  Update ground motion
    ------------------------------------------

    local moveTargetPos = self:ComputeLongTermTarget(player)

    -- The motion object outlives the player entity: a respawn or an evolve must not inherit a climb
    -- that is still in progress. Build 345 also clears self.offMeshMove here; ours is bishop's
    -- bot.offNavMesh and bishop owns that field.
    if self.stuckStatePlayerId ~= player:GetId() then
        self.stuckStatePlayerId = player:GetId()
        self.ventClimbWatch, self.ventClimbBailUntil, self.ventDropUntil, self.wallPinSince = nil
        self.fadeVentBlinkLink = nil
        self.netStuckPos, self.netStuckSince, self.netStuckRegenTime = nil
    end

    self.inVent = false
    self.ventAhead = false
    self.ventAheadRise = nil
    self.lerkWalksVent = false
    self.fadeVentBlinkAim = nil
    -- Not build 345: bishop takes bots off automatic pathing by hand (lua/bishop/global/Vents.lua and
    -- Stuck.lua set bot.overridePathing, which the three setters at the bottom of this file honour). While
    -- it does that the climb below is bishop's own precomputed vent route and not a navmesh climb the
    -- engine can suspend, so reporting a failure for it would blacklist a mouth for every other bot.
    -- The gate is what keeps the fallback honest: with it false nothing here runs, so the vent fields stay
    -- at the values just written above and the bot moves as it did before this file was touched - the one
    -- exception being self.lastFloorPos, which nothing reads unless the gate is true.
    local handDriven = self.bot and self.bot.overridePathing
    if kHasBotVentPathing and not handDriven and (player:isa("Lerk") or player:isa("Fade") or player:isa("Skulk")) then
        self.inVent = BotPathing_GetIsVent(player, currentPos)
        self.inVentSince = self.inVent and (self.inVentSince or now) or nil
        local pathPoint = self.currPathPoints and self.currPathPoints[self.currPathPointsIt]
        local nextPoint = pathPoint or moveTargetPos
        local pathInfo = pathPoint and self:GetPathPointInfo(self.currPathPointsIt)
        local ventAtNext
        if pathInfo then
            ventAtNext = BotPathing_GetIsVentInfo(pathInfo)
        else
            ventAtNext = BotPathing_GetIsVent(player, nextPoint)
        end
        local nextRise = nextPoint and nextPoint.y - (pathPoint and kPathPointHeight or 0) - currentPos.y
        self.ventAhead = nextPoint ~= nil and currentPos:GetDistance(nextPoint) <= kVentLookahead and ventAtNext
        if self.ventAhead then
            self.ventAheadRise = nextRise
        end
        -- Fly the flat runs of a duct; walk the step into a low mouth, the first second inside, the
        -- mouth itself and any rise inside, where flying lifts the lerk into a lip and out again.
        local flatRun = self.inVent and now - self.inVentSince > kLerkVentSettleTime and ventAtNext
                and nextRise <= kLerkVentWalkMaxRise
        self.lerkWalksVent = player:isa("Lerk") and ((self.inVent and not flatRun) or (not self.inVent and self.ventAhead
                and player:GetIsOnGround() and self.ventAheadRise <= kLerkVentWalkMaxRise))
        -- Just under the lip the path start snaps back into the duct, and a flying lerk would
        -- flap up to the mouth again, a fade blink back in. So they walk off the lip toward the
        -- floor and fall.
        if player:isa("Lerk") or player:isa("Fade") then
            local drop = self.inVent and not isInCombat and self:GetDropAhead(currentPos)
            if drop then
                self.ventDropTo = drop
                self.ventDropUntil = now + kLerkDropTime
            end
            if self.ventDropUntil and now < self.ventDropUntil and currentPos.y - self.ventDropTo.y > kVentClimbMinRise
                    and not (isInCombat and player:isa("Fade")) then
                self.lerkWalksVent = player:isa("Lerk")
            else
                self.ventDropUntil = nil
            end
        end
        self:UpdateVentClimbWatch(player, currentPos, now, moveTargetPos ~= nil and not isInCombat)
        if player:isa("Fade") then
            if self.ventDropUntil or isInCombat or moveTargetPos == nil then
                self.fadeVentBlinkLink = nil
            elseif self.inVent then
                self.fadeVentBlinkLink = nil
                self.fadeVentBlinkAim = self:GetFadeDuctBlinkAim(player, currentPos)
            else
                self.fadeVentBlinkAim = self:GetFadeVentBlinkAim(player, currentPos)
            end
        end
        self:UpdateWallPin(player, currentPos, now, self.desiredMoveTarget ~= nil
                and not (self.bot and self.bot.offNavMesh) and not isInCombat)
    end
    local lerkGrounded = self.lerkWalksVent

    if moveTargetPos ~= nil and not player:isa("Embryo") then

        distToTarget = currentPos:GetDistance(moveTargetPos)
        
        if distToTarget <= 0.01 then

            -- Basically arrived, stay here
            self.currMoveDir = Vector(0,0,0)

        else

            local updateMoveDir = self.nextMoveUpdate <= now
            local unstuckDuration = 1.2
            isStuck = not self.ignoreStuck and (delta:GetLength() < 1e-2 or self.unstuckUntil > now)

            if not isGroundMover and not isStuck and not isSneaking then
                if not self.lastFlyingPos then
                    self.lastFlyingPos = currentPos
                    self.lastFlyingTime = Shared.GetTime()
                else
                    if self.lastFlyingTime + 3 < Shared.GetTime() then
                        local flyingDelta = currentPos - self.lastFlyingPos
                        if not self.ignoreStuck and flyingDelta:GetLength() < 2.5 then
                            isStuck = true
                            self.unstuckUntil = now + unstuckDuration * math.random()
                        else
                            self.lastFlyingPos = currentPos
                            self.lastFlyingTime = Shared.GetTime()
                        end
                    end
                end
            end

            -- are we moving towards our move target?
            local forwardProgress = self.desiredMoveTarget and delta:GetUnit():DotProduct((self.currMoveDir):GetUnit())

            if self.desiredMoveTarget and isGroundMover and (not isStuck and (forwardProgress < 0.9 or delta:GetLength() < 1e-2)) then
            -- not actually stuck, just want to try to jump over the obstacle
                local moveTargetDelta = self.desiredMoveTarget - player:GetOrigin()
                local vertDist = math.abs(moveTargetDelta.y)

                if not self.ignoreStuck and vertDist > 0.5 and vertDist > moveTargetDelta:GetLengthXZ() then
                    isStuck = true
                    -- but not actually stuck! we just want the random movement/jumping
                    self.lastStuckPos = nil
                    self.lastStuckTime = nil
                    self.unstuckUntil = now + unstuckDuration * math.random()
                end
            end


            if updateMoveDir then

                self.nextMoveUpdate = now + kPlayerBrainTickFrametime
                -- If we have not actually moved much since last frame, then maybe pathing is failing us
                -- So for now, move in a random direction for a bit and jump
                if isStuck and not isSneaking then

                    if not self.lastStuckPos or (currentPos - self.lastStuckPos):GetLength() > minDistToUnstuck then
                        self.lastStuckPos = currentPos
                        self.lastStuckTime = now
                    end

                    if self.unstuckUntil < now then
                        -- Move randomly during Xs
                        self.unstuckUntil = now + unstuckDuration * math.random()

                        self.currMoveDir = GetRandomDirXZ() - GetNormalizedVectorXZ(viewCoords.zAxis) * GetSign((forwardProgress or 0) + 0.0001)

                        if isGroundMover then
                            doJump = true
                            self.lastJumpTime = Shared.GetTime()
                            self:SetDesiredMoveDirection(self.currMoveDir)
                        else
                            self.currMoveDir.y = math.sin(Shared.GetTime() * 0.3) * 4 - 2
                            self.desiredViewTarget = nil
                            groundPoint = nil
                        end

                        self.currMoveDir:Normalize()

                    end

                elseif distToTarget <= 1.01 then
                -- Bishop: a hair over 1.0, so that a target computed as exactly 1m out is not read as
                -- "still far away" and sent through the expensive pathing call every tick.

                    -- Optimization: If we are close enough to target, just shoot straight for it.
                    -- We assume that things like lava pits will be reasonably large so this shortcut will
                    -- not cause bots to fall in
                    -- NOTE NOTE STEVETEMP TODO: We should add a visiblity check here. Otherwise, units will try to go through walls
                    self.currMoveDir = (moveTargetPos - currentPos):GetUnit()

                    if self.lastStuckPos then
                        self.lastStuckPos = nil
                        self.lastStuckTime = nil
                    end

                else

                    -- We are pretty far - do the expensive pathing call
                    self:GetOptimalMoveDirection(currentPos, moveTargetPos, player)

                    if self.lastStuckPos and (currentPos - self.lastStuckPos):GetLength() > minDistToUnstuck then
                        self.lastStuckPos = nil
                        self.lastStuckTime = nil
                    end

                    --[[
                    if groundPoint then

                        local wantedHeight = self:ComputePathHeightMean(groundPoint, self.currPathPointsIt, 4.0)

                        if player:isa("Fade") then
                            -- wantedHeight = wantedHeight + 1.3
                            wantedHeight = currentPos.y
                        elseif player:isa("Lerk") then
                            wantedHeight = wantedHeight + 1.1
                        elseif player:isa("Skulk") then
                            wantedHeight = wantedHeight + 0.4
                        end

                        -- adjust move direction to ensure bots stay off the ground as needed
                        local heightDiff = wantedHeight - currentPos.y

                        if math.abs(heightDiff) > 0.4 then
                            self.currMoveDir.y = heightDiff
                        else
                            self.currMoveDir.y = 0.0
                        end

                    end
                    --]]

                    --[[
                    McG: I'm removing this for now, because it just adds a bunch of crap pathing, sends Bots into walls, gets stuck in corners, etc, etc.
                    if isSneaking then

                        local time = Shared.GetTime()
                        local strafeTarget = self.currMoveDir:CrossProduct(Vector(0,1,0))
                        strafeTarget:Normalize()

                        -- numbers chosen arbitrarily to give some appearance of sneaking
                        strafeTarget = strafeTarget * ConditionalValue( math.sin(time * 1.5 ) + math.sin(time * 0.2 ) > 0 , -1, 1)
                        strafeTarget = (strafeTarget + self.currMoveDir):GetUnit()

                        if strafeTarget:GetLengthSquared() > 0 then
                            self.currMoveDir = strafeTarget
                        end

                    end
                    --]]

                end

                self.currMoveTime = Shared.GetTime()

            end

            self.lastMovedPos = currentPos
        end

    else

        -- Did not want to move anywhere - stay still
        self.currMoveDir = Vector(0,0,0)

    end

    --Need specific one-off for Marines, so they can navigate PhaseGates cleanly
    local skipOnNavMeshTweak = false
    if player:isa("Marine") then
        if self.bot and self.bot.brain and self.bot.brain.lastGateId ~= nil then    --Note: have to check for .brain because lazy-init garbage
            skipOnNavMeshTweak = true
        end
    end

    -- don't move there if it's off pathing
    -- bot.offNavMesh is bishop's again (Stuck.lua sets it to walk a bot off the mesh on purpose); without
    -- the extra test the pull-back below drags it straight back onto the navmesh every tick.
    local forceOffNavMesh = self.bot and self.bot.offNavMesh
    if self.desiredMoveDirection and distToTarget <= 2.0 and not skipOnNavMeshTweak and not forceOffNavMesh then 
        local roughNextPoint = currentPos + self.currMoveDir * delta:GetLength()
        local closestPoint = BotPathing_GetClosestPoint(player, roughNextPoint)
        if closestPoint and groundPoint and
                ((closestPoint - roughNextPoint):GetLengthXZ() > maxDistOffPath) and
                ((groundPoint - currentPos):GetLengthXZ() > 0.1) then
            self.currMoveDir = (closestPoint - currentPos):GetUnit()
        end
    end

    -- Steer off the lip of a duct the bot is high above, so it walks out and falls instead of
    -- flapping back up to the mouth. Paired with the vent block at the top of this function.
    if self.ventDropUntil and (self.lerkWalksVent or player:isa("Fade")) and self.currMoveDir:GetLength() > 1e-4 then
        local toDrop = self.ventDropTo - currentPos
        toDrop.y = 0
        if toDrop:GetLength() > 0.3 then
            self.currMoveDir = toDrop:GetUnit()
        end
    end

    ------------------------------------------
    --  View direction
    ------------------------------------------
    local desiredDir
    if self.desiredViewTarget ~= nil then

        -- Look at target
        desiredDir = (self.desiredViewTarget - eyePos):GetUnit()

    elseif self.currMoveDir:GetLength() > 1e-4 and not isStuck then

        -- Look in move dir
        if self:isa("Marine") or self:isa("Exo") then
            desiredDir = self:GetCurPathLook(eyePos) -- self.currMoveDir
        else
            desiredDir = self.currMoveDir
            if isGroundMover or player:isa("Skulk") then
                desiredDir.y = 0.0  -- pathing points are slightly above ground, which leads to funny looking-up
            end
            desiredDir = desiredDir:GetUnit()
        end

        if player:isa("Exo") or player:isa("Marine") or player:isa("Fade") then
            if doJump or not onGround then
                desiredDir.y = 0.2
            else
                desiredDir.y = 0.0  -- pathing points are slightly above ground, which leads to funny looking-up
            end
        end

        -- Not build 345's test on purpose: a lerk that is walking a duct or dropping out of one must not
        -- be thrown into the combat juke wave on top of it.
        if player:isa("Lerk") and not lerkGrounded and not self.inVent and isInCombat and distToTarget > 8.5
                and (not HasMixin(player, "Live") or player:GetHealthScalar() < 0.75) then
        -- lerk juking, use a very aggressive sine wave to simulate "good player" lerk movements

            -- Bishop's retune: at 5.78/8.35 and 0.8 amplitude the wave is faster than the Lerk can answer,
            -- and the negative half of it pointed the bot at the floor, so it is slowed, halved and lifted
            -- whenever the bot has already dropped below its navmesh point.
            desiredDir.y = (math.sin(now * 2.48) + math.cos(now * 0.9)) * 0.4      --BOT-TODO Tune based on "allowable" space for X Location(segment) (note, this would be usefil for JP-Marine too)

            if groundPoint and currentPos.y < groundPoint.y then
                desiredDir.y = 0.2
            end

            -- A Lerk headbutting a wall has its eyePos through the wall, so the cast starts from the
            -- engagement point (rough centre) and goes through the shared one-per-tick cache.
            local engagement = player:GetEngagementPoint()
            local trace = GetTargetTrace(player, engagement, engagement + desiredDir * 3)

            -- emergency dive/climb back to "normal" levels if we detect we're going to fly into something while attempting to juke
            if (trace and trace.fraction < 1) or (groundPoint and (currentPos.y - groundPoint.y) > 2.0) then

                -- heading for a doorway rather than a wall: one crouch tap ducks the Lerk under it. Consumed
                -- by lua/bishop/global/PlayerBot_Server.lua, which posts onto the pinned PlayerBot file.
                if groundPoint and currentPos.y - groundPoint.y > 2.75 then
                    self.shouldCrouch = true
                end

                desiredDir = self:GetCurPathLook(eyePos)
                desiredDir.y = desiredDir.y - 0.3 -- fallback approximation

                if trace and groundPoint then
                    -- better approximation using angle to the ground to pick a vertical look component
                    -- still not perfect but would need round-trip through a Coords for actual mathematically-correct rotation
                    local heightDiff = 0.8 - (currentPos.y - groundPoint.y)
                    local desiredAng = math.atan2(heightDiff, (trace.endPoint - currentPos):GetLengthXZ() * 0.8) -- increase the vertical dive factor here with tuned constants
                    desiredDir.y = math.sin(desiredAng)

                    -- the same angle measured from under the navmesh point is a climb, not a dive
                    if currentPos.y < groundPoint.y then
                        desiredDir.y = -desiredDir.y
                    end
                end
            end

        else
            -- calculate the height off the ground we want to attempt to reach
            local desiredHeight = groundPoint and groundPoint.y + 1.1 or 0
            local desiredDist = 4.0

            -- Determine if we're going to run into anything and adjust our "achievable distance"
            -- this is expensive!!!(-ish, only 8-10us)
            -- Bishop: only the three fliers read the result, so the cast is dropped for everyone else, moved
            -- to the engagement point and put through the shared one-per-tick cache.
            if player:isa("Lerk") or player:isa("Skulk") or player:isa("Fade") then
                local traceDir = self.currMoveDir
                if player:isa("Lerk") or player:isa("Fade") then
                    traceDir = player:GetVelocity():GetUnit()
                end

                local engagement = player:GetEngagementPoint()
                local trace = GetTargetTrace(player, engagement, engagement + traceDir * desiredDist)

                if trace and trace.fraction < 1 then
                    desiredDist = (trace.endPoint - currentPos):GetLengthXZ()
                end
            end

            if player:isa("Skulk") then
                -- Build 345: path points sit 0.9 m above the mesh, so inside a duct the short trace
                -- distance turns the mean into a steep climb onto the ceiling. Bishop's + 0.2 outside a
                -- vent is kept - 345 changed it together with the trace retune, which is not ported.
                local heightAvg = groundPoint and self:ComputePathHeightMean(groundPoint, self.currPathPointsIt, 3.0)
                        + (self.inVent and -0.7 or 0.2)
                desiredHeight = heightAvg or currentPos.y
                local climbTop = self:GetClimbTop(currentPos)
                if climbTop and climbTop > currentPos.y + kSkulkClimbMinRise then
                    desiredHeight = math.max(desiredHeight, climbTop + kSkulkClimbTopClearance)
                end

            elseif player:isa("Fade") then
            -- Bishop: 1.3 above the four metre path mean had Fades looking at the ceiling.
                local heightAvg = groundPoint and self:ComputePathHeightMean(groundPoint, self.currPathPointsIt, 4.0) + 0.5
                desiredDir.y = 0

                if isInCombat and distToTarget < 8.5 then
                    desiredHeight = moveTargetPos.y
                else
                    desiredHeight = heightAvg or currentPos.y
                end

            elseif lerkGrounded then
                -- Walking a duct or dropping out of one: keep it on the floor line instead of letting the
                -- cruise height pull it back up into the lip.
                desiredDir.y = 0
                desiredHeight = currentPos.y

            elseif player:isa("Lerk") and not isInCombat then
                desiredDir.y = 0

                local fromPoint = groundPoint or Vector(currentPos.x, self.lastGroundHeight or currentPos.y, currentPos.z)
                local heightMean = self:ComputePathHeightMean(fromPoint, self.currPathPointsIt, 4.0)

                if not self.lastGroundHeight then
                    self.lastGroundHeight = heightMean
                end

                heightMean = Lerp(self.lastGroundHeight, heightMean, 0.8)

                if self.currPathPoints and #self.currPathPoints > 0 then

                    -- Find the next point we'll be attempting to move to
                    local nextPointIdx = self:ComputeNextPathPointIndex(eyePos, self.currPathPointsIt, 6)
                    local nextPoint = self.currPathPoints[nextPointIdx]

                    local currentPoint = self.currPathPoints[self.currPathPointsIt]
                    local steerDist = (currentPoint - currentPos):GetLengthXZ()

                    local nextDir = GetNormalizedVectorXZ(nextPoint - currentPoint)
                    local progress = Clamp(steerDist / 4.0, 0.0, 1.0)

                    -- Progressively steer towards our next path point
                    desiredDir = Lerp(desiredDir, nextDir, 1.0 - progress)

                end

                -- gentle up/down gliding flight pattern
                -- Bishop: 1.3 let Lerks brush the ground on the low half of the wave.
                local height = 1.5 + (math.sin(now * 1.45) + math.cos(now * 2.15)) * 0.45
                desiredHeight = heightMean + height

            end

            if player:isa("Lerk") or player:isa("Skulk") or player:isa("Fade") then

                local yaw = GetYawFromVector(desiredDir)
                -- Not taken from Bishop here on purpose: its fork (lua/bishop/global/BotMotion.lua, deleted
                -- from this package once the deltas landed here) negated both the atan2 and the sine, which
                -- lands the finished y on the right side but makes the slerp interpolate
                -- from player:GetViewAngles().pitch against a target of the opposite sign - NS2's own
                -- GetPitchFromVector, used six lines down at the view compose, returns a negative pitch for
                -- an upward vector, so the 344 "-atan2 / -sin" pairing is the one that agrees with it. The
                -- net of Bishop's version is that a bot already pitched where it wants to go barely moves,
                -- and one pitched the other way is pushed past the target.
                local pitch = -math.atan2(desiredHeight - currentPos.y, desiredDist)

                local currentPitch = player:GetViewAngles().pitch
                local newPitch = SlerpRadians(currentPitch, pitch, 0.8)

                desiredDir = Vector(math.sin(yaw), -math.sin(newPitch), math.cos(yaw))

                -- Bishop: the obstacle the cast above stopped at need not be on the floor - it can be a
                -- rafter, and the climb it asks for would then put the Lerk into it. groundPoint is nil for
                -- a flier in unstuck mode, hence the test rather than Bishop's bare index.
                if player:isa("Lerk") and desiredDist < 0.5 and desiredDir.y > 0
                        and groundPoint and currentPos.y > groundPoint.y then
                    desiredDir.y = -desiredDir.y
                end

            end

        end

        desiredDir:Normalize()

    else
        -- leave it alone
    end

    if desiredDir then
        -- TODO: change the frametime to the actual time spent
        -- since we could be in combat doing 26fps or out of combat and doing 8fps
        local slerpSpeed = kPlayerBrainTickFrametime * self:GetRotateSpeed()

        if self.snapViewTarget and self.desiredViewTarget ~= nil then
            slerpSpeed = math.pi
        end

        local currentYaw = player:GetViewAngles().yaw
        local targetYaw = GetYawFromVector(desiredDir)

        local newYaw = SlerpRadians(currentYaw, targetYaw, slerpSpeed)

        local currentPitch = player:GetViewAngles().pitch
        local targetPitch = GetPitchFromVector(desiredDir)
        local newPitch = SlerpRadians(currentPitch, targetPitch, slerpSpeed)

        -- Bishop: 344 scales the horizontal pair by the XZ length of the pre-slerp desiredDir while taking
        -- y from the interpolated pitch, so the three components are not a point on the unit sphere unless
        -- that length happens to be cos(pitch). cos(pitch) is the length the slerped pitch actually leaves
        -- them, and GetUnit below stops being a rescue and becomes a no-op.
        local cosPitch = math.cos(newPitch)
        local inBetween = Vector(math.sin(newYaw) * cosPitch, -math.sin(newPitch), math.cos(newYaw) * cosPitch)
        self.currViewDir = inBetween:GetUnit()

    end

    if player:isa("Exo") and (self.lastJumpTime and self.lastJumpTime > Shared.GetTime() - 2) then
        doJump = true
    end

    if moveTargetPos ~= nil and not (self.bot and self.bot.overridePathing)
            and self.currMoveDir:GetLength() > 1e-4 then
        if not self.netStuckPos or (currentPos - self.netStuckPos):GetLength() > kNetStuckMinDistance then
            self.netStuckPos = Vector(currentPos.x, currentPos.y, currentPos.z)
            self.netStuckSince = now
            self.netStuckRegenTime = nil
        elseif self.netStuckSince + kNetStuckKillTime < now then
            player:Kill(nil, nil, player:GetOrigin())
            self.netStuckPos = nil
            self.netStuckSince = nil
            self.netStuckRegenTime = nil
        elseif not self.netStuckRegenTime or self.netStuckRegenTime + kNetStuckPathRegenTime < now then
            self.netStuckRegenTime = now
            self.forcePathRegen = true
            self.nextMoveUpdate = 0
        end
    else
        self.netStuckPos = nil
        self.netStuckSince = nil
        self.netStuckRegenTime = nil
    end

    if self.lastStuckPos and self.lastStuckTime and
            (currentPos - self.lastStuckPos):GetLength() < minDistToUnstuck and
            self.lastStuckTime + timeToBeStuck < now then

        -- we've been stuck for a very long time... we can't get out
        player:Kill(nil, nil, player:GetOrigin())
        self.lastStuckPos = nil
        self.lastStuckTime = nil
    end

    if self.ventClimbBailUntil and now < self.ventClimbBailUntil and player:isa("Skulk") and not isInCombat
            and currentPos.y - self.ventClimbBailTo.y > kVentClimbMinRise then
        -- Jump off the wall, back to the floor below.
        local toFloor = self.ventClimbBailTo - currentPos
        toFloor.y = 0
        if toFloor:GetLength() > 0.3 then
            self.currMoveDir = toFloor:GetUnit()
        end
        doJump = true
    end

    if self.fadeVentBlinkAim then
        -- Blink goes where the fade looks.
        local toAim = self.fadeVentBlinkAim - currentPos
        if toAim:GetLength() > 0.1 then
            self.currViewDir = toAim:GetUnit()
            self.currMoveDir = self.currViewDir
        end
    end

    return self.currViewDir, self.currMoveDir, doJump

end

------------------------------------------
--  Higher-level logic interface
--  bot.overridePathing is set by the bishop mod (lua/bishop/global/Stuck.lua and Vents.lua) when a brain
--  takes a bot off automatic pathing and drives it by hand. These three setters are the only way the brains
--  have of being refused, so the guard has to live here - bishop's own BotMotion replace hook loses the
--  ModLoader single-slot race against this file (CNBalanceReforge is Priority 1, bishop is Priority 10, and
--  core/lua/ModLoader.lua sorts entries by Priority descending, so the lower one registers last and keeps
--  the slot).
------------------------------------------
function BotMotion:SetDesiredMoveTarget(toPoint)

    if self.bot and self.bot.overridePathing then
        return
    end

    -- Mutually exclusive
    self:SetDesiredMoveDirection(nil)

    if not VectorsApproxEqual( toPoint, self.desiredMoveTarget, 1e-4 ) then
        self.desiredMoveTarget = toPoint
        self.desiredMoveDirection = nil
        self.forcePathRegen = true -- TODO: if target is far, we could still reuse the same path and regen later
    end

end

------------------------------------------
--  Higher-level logic interface
------------------------------------------
-- Note: while a move direction is set, it overrides a target set by SetDesiredMoveTarget
function BotMotion:SetDesiredMoveDirection(direction)

    if self.bot and self.bot.overridePathing then
        return
    end

    if not VectorsApproxEqual( direction, self.desiredMoveDirection, 1e-4 ) then
        self.desiredMoveDirection = direction
        self.desiredMoveTarget = nil
    end

end

------------------------------------------
--  Higher-level logic interface
--  Set to nil to clear view target
------------------------------------------
function BotMotion:SetDesiredViewTarget(target, snap)

    if self.bot and self.bot.overridePathing then
        return
    end

    self.desiredViewTarget = target
    self.snapViewTarget = snap == true

end

function BotMotion:GetDesiredViewTarget()
    return self.desiredViewTarget
end

------------------------------------------
--  Utils to handle the path
--  Can be used to make the bot retreat easily or follow a precomputed path
------------------------------------------

function BotMotion:GetPath()

   return self.currPathPoints

end

function BotMotion:GetPathIndex()

   return self.currPathPointsIt

end

------------------------------------------
--  Vent state, for the brains. Ported from build 345 so that upgrading the pinned brain bodies is a
--  merge and not a hunt for missing methods: the 344 brains loaded today never call any of these, and
--  each of them reads a field the vent block of OnGenerateMove resets every tick, so all five answer
--  the build 344 default (false / nil) as long as the path info is switched off.
------------------------------------------

function BotMotion:GetIsInVent()
    return self.inVent == true
end

function BotMotion:GetIsVentAhead()
    return self.ventAhead == true
end

function BotMotion:GetLerkWalksVent()
    return self.lerkWalksVent == true
end

function BotMotion:GetFadeNearVent()
    return self.inVent == true or self.ventDropUntil ~= nil or (self.ventAhead == true and self.ventAheadRise <= kFadeVentMaxRise)
end

-- true: hold blink toward a raised vent mouth; false: at one without the energy, no blink or hop; nil: no say.
function BotMotion:GetFadeVentBlink()
    if self.fadeVentBlinkAim == nil then
        return nil
    end
    return self.fadeVentBlinkAim ~= false
end
