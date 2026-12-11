Script.Load("lua/Globals.lua")
Script.Load("lua/Utility.lua")

Script.Load("lua/bishop/BishopUtility.lua")
Script.Load("lua/bishop/alien/Lifeform.lua")
Script.Load("lua/bishop/alien/Pack.lua")

Bishop.debug.FileEntry(debug.getinfo(1, "S"))

local DebugLine = DebugLine
local ipairs = ipairs
local IsValid = IsValid
local Shared_GetTime = Shared.GetTime
local table_insert = table.insert
local table_random = table.random

local CreatePack = Bishop.alien.pack.CreatePack
local GetBackpedalVector = Bishop.utility.GetBackpedalVector
local GetCurrentLifeform = Bishop.alien.lifeform.GetCurrentLifeform
local GetMaxPackSize = Bishop.alien.pack.GetMaxPackSize
local GetMoveFunction = Bishop.utility.GetMoveFunction
local GetPackSize = Bishop.alien.pack.GetPackSize
local IsFacing = Bishop.utility.IsFacing
local JoinPack = Bishop.alien.pack.JoinPack
local kNilAction = Bishop.lib.constants.kNilAction
local LeavePack = Bishop.alien.pack.LeavePack
local MergePack = Bishop.alien.pack.MergePack
local PackLog = Bishop.debug.PackLog
local SearchMemoriesForAny = Bishop.utility.SearchMemoriesForAny
local sharedObjectives = Bishop.alien.objectives

--------------------------------------------------------------------------------
-- Constants.
--------------------------------------------------------------------------------

local kAlienTeamType = kAlienTeamType
local kDebugBodyblock = Bishop.debug.bodyBlock
local kDebugPack = Bishop.debug.pack

--------------------------------------------------------------------------------
-- Join packs when encountering fellow hive members.
--------------------------------------------------------------------------------
-- Having this system be dynamic allows for the occasional free roaming alien,
-- but ultimately encourages teamwork.

local kTimeBetweenPackScans = 1
local kMaxRangeForPackFormationSqr = 15 * 15

local function GetTeammateBrainWithinPackRange(brain)
  local nearestAlien = brain:GetSenses():Get("ent_teammate_nearest")

  if not IsValid(nearestAlien.entity)
      or nearestAlien.entity.isHallucination
      or not nearestAlien.entity:GetClient()
      or not nearestAlien.entity:GetClient():GetIsVirtual()
      or nearestAlien.distanceSqr > kMaxRangeForPackFormationSqr then
    return nil
  end

  -- Some literal hive mind shit.
  return nearestAlien.entity:GetControllingBot().brain
end

local function JoinOrFormPack(brain)
  local brainWithinRange = GetTeammateBrainWithinPackRange(brain)

  if not brainWithinRange then
    return
  end

  if not brainWithinRange.pack then
    CreatePack(brain)

    if brain.pack then
      JoinPack(brain.pack, brainWithinRange)
    end
  else
    JoinPack(brainWithinRange.pack, brain)
  end
end

local function AttemptPackMerge(brain)
  local brainWithinRange = GetTeammateBrainWithinPackRange(brain)

  if not brainWithinRange then
    return
  end

  if brainWithinRange.pack and brain.pack ~= brainWithinRange.pack then
    MergePack(brain.pack, brainWithinRange.pack)
  end
end

--------------------------------------------------------------------------------
-- Move around with the pack.
--------------------------------------------------------------------------------
-- This is a low priority objective, and can be overridden by all actions and
-- other lifeform responsibilities. Aliens are allowed the opportunity to
-- reconsider their objective after being in combat, as they may need to
-- retreat.

local kFollowDistance = 3

local function PerformMoveWithPack(move, bot, brain, alien, action)
  local eyePos = alien:GetEyePos()
  local target = action.target
  local distance = GetDistanceToTouch(eyePos, target)

  if alien:GetIsInCombat() or not target:GetIsAlive() then
    return true
  end

  brain.teamBrain:UnassignBot(bot)
  local engagementPoint = target:GetEngagementPoint()
  local motion = bot:GetMotion()

  if distance > kFollowDistance then
    motion:SetDesiredViewTarget(target:GetOrigin())
    action.Move(eyePos, engagementPoint, bot, brain, move)
  else
    -- The approach above parks the view target on the leader's origin. Inside
    -- kFollowDistance that is a point below the follower's own eyes, so the
    -- pitch pins to the floor and the yaw swings with every shuffle, and
    -- nothing in this branch re-aims it. Release it and let BotMotion steer the
    -- view off the move direction instead.
    motion:SetDesiredViewTarget()

    if not IsFacing(target, alien:GetOrigin()) then
      motion:SetDesiredMoveTarget()
    else
      local backpedalVector = GetBackpedalVector(alien, target)
      if kDebugBodyblock then
        DebugLine(eyePos, eyePos + backpedalVector * 3, 1/4, 1, 0, 0, 1)
      end
      if bot.offNavMesh then
        LeavePack(brain)
      end
      motion:SetDesiredMoveDirection(backpedalVector)
    end
  end
end

local function ValidateMoveWithPack(bot, brain, alien, action)
  if not brain.pack or brain.pack.leader ~= action.leader
      or not IsValid(action.target) or not IsValid(brain.player) then
    return false
  end

  return true
end

--------------------------------------------------------------------------------
-- Pack leaders advance instead of holding position.
--------------------------------------------------------------------------------
-- MoveWithPack is a follower objective: a leader has nobody to follow, and
-- AssaultTechPoint needs both a nearly full pack and a tech point inside its
-- tunnel range. A leader that failed both returned kNilAction and stood still
-- while its followers orbited it. It now walks the pack onto the nearest thing
-- the team knows about and reconsiders on a timeout, the same way a marine
-- fireteam leader does.

local kLeadDistanceSqr = 5 * 5 -- Squared distance treated as arrived.
local kLeadLogInterval = 5     -- Seconds between leadership log lines.
local kLeadTimeout = 10        -- Seconds before the target is re-picked.
local kLeadMinTargetDistanceSqr = 10 * 10 -- Targets under our feet are not worth walking to.
local kLeadStuckDistance = 6   -- Less than this over one lead window means the leader is stuck.
local kLeadStallTime = 3       -- Seconds a leader may make no ground before it drops the target.
local kLeadStallDistance = 1.5 -- Less than this within kLeadStallTime means it is wedged.

-- Structures worth closing on. Deliberately its own list rather than the one
-- PressureBuilding keeps: a leader moves the whole pack, so an isolated sentry
-- or a harasser's random outpost is not a reason to march.
local kLeadBuildingTypes = {
  kMinimapBlipType.CommandStation,
  kMinimapBlipType.Extractor,
  kMinimapBlipType.PhaseGate,
  kMinimapBlipType.Armory,
  kMinimapBlipType.AdvancedArmory,
  kMinimapBlipType.Observatory
}

---Returns the memory of the targets the pack already reached.
---@param pack AlienPack
---@return table
local function GetVisitedTargets(pack)
  local visitedTargets = pack.visitedTargets

  if not visitedTargets then
    visitedTargets = {}
    pack.visitedTargets = visitedTargets
  end

  return visitedTargets
end

---Builds a key for a world position so the pack does not walk to the same
---place twice. A moving enemy changes the key, so it stays targetable.
---@param pos Vector
---@return string
local function GetPositionKey(pos)
  return string.format("pos:%d:%d:%d", math.floor(pos.x / 5),
    math.floor(pos.y / 5), math.floor(pos.z / 5))
end

---Selects a position for the pack leader to advance the pack to.
---@param brain PlayerBrain
---@param alien Player
---@return Vector? targetPos
---@return string? source
---@return string? targetKey
local function GetLeadTargetPosition(brain, alien)
  local visitedTargets = GetVisitedTargets(brain.pack)
  local targetKey

  -- Contact outranks map control: a pack that already knows where a marine is
  -- should close on that rather than on a building.
  local threat = brain:GetSenses():Get("mem_threat_nearest")
  local memory = threat and threat.memory

  if memory and memory.lastSeenPos then
    local key = GetPositionKey(memory.lastSeenPos)

    if not visitedTargets[key] then
      return memory.lastSeenPos, "contact", key
    end
  end

  local origin = alien:GetOrigin()
  local targetPos, bestDistanceSqr

  for _, mem in ipairs(SearchMemoriesForAny(kAlienTeamType,
      kLeadBuildingTypes)) do
    local pos = mem.lastSeenPos

    if pos then
      local key = GetPositionKey(pos)

      if not visitedTargets[key] then
        local distanceSqr = origin:GetDistanceSquared(pos)

        if not bestDistanceSqr or distanceSqr < bestDistanceSqr then
          targetPos, bestDistanceSqr = pos, distanceSqr
          targetKey = key
        end
      end
    end
  end

  if targetPos then
    return targetPos, "building", targetKey
  end

  -- The two sources above are all memory, so at round start a leader had
  -- nothing and returned kNilAction while its followers kept orbiting it at the
  -- hive. The layers below are map facts instead of memories. Nearest free tech
  -- point outside the hive room.
  --
  -- A free tech point stays free, the pack never builds on it, so it never
  -- leaves the unclaimed list. Picking the nearest one is therefore a fixed
  -- point of this function: once the leader stands on it, the next pick is the
  -- same one and the pack freezes there. The pack remembers the targets it
  -- already reached so the leader keeps moving.
  local homeLocation = brain.teamBrain.initialTechPointLoc
  targetPos, bestDistanceSqr = nil, nil

  for _, techPoint in ipairs(brain:GetSenses():Get("ent_techPoints_unclaimed")
      or {}) do
    local key = "tp:" .. tostring(techPoint:GetId())

    if techPoint:GetLocationName() ~= homeLocation
        and not visitedTargets[key] then
      local pos = techPoint:GetOrigin()
      local distanceSqr = origin:GetDistanceSquared(pos)

      if distanceSqr > kLeadMinTargetDistanceSqr
          and (not bestDistanceSqr or distanceSqr < bestDistanceSqr) then
        targetPos, bestDistanceSqr, targetKey = pos, distanceSqr, key
      end
    end
  end

  if targetPos then
    return targetPos, "tech point", targetKey
  end

  -- Every free tech point is already under the hive, so there is nothing local
  -- to take. Head for the marine natural, the direction the pack has to expand
  -- in regardless.
  local marineBrain = GetTeamBrain(kMarineTeamType)
  local marineLocation = marineBrain and marineBrain.initialTechPointLoc

  if marineLocation then
    local key = "loc:" .. marineLocation

    if not visitedTargets[key] then
      local pos =
        GetLocationGraph():GetExplorePointForLocationName(marineLocation)

      if pos then
        return pos, "marine natural", key
      end
    end
  end

  -- Everything worth walking to has been reached already. Standing still is
  -- the one outcome the pack must not produce, so fall back to a free tech
  -- point that is still worth the walk. The random pick has no fixed point and
  -- the minimum distance keeps the leader off the spot it already stands on.
  local fallbackTechPoints = {}

  for _, techPoint in ipairs(brain:GetSenses():Get("ent_techPoints_unclaimed")
      or {}) do
    if techPoint:GetLocationName() ~= homeLocation then
      local distanceSqr = origin:GetDistanceSquared(techPoint:GetOrigin())

      if distanceSqr > kLeadMinTargetDistanceSqr then
        table_insert(fallbackTechPoints, techPoint)
      end
    end
  end

  local fallbackTechPoint = table_random(fallbackTechPoints)

  if fallbackTechPoint then
    return fallbackTechPoint:GetOrigin(), "tech point",
      "tp:" .. tostring(fallbackTechPoint:GetId())
  end

  if marineLocation then
    local pos =
      GetLocationGraph():GetExplorePointForLocationName(marineLocation)

    if pos then
      return pos, "marine natural", "loc:" .. marineLocation
    end
  end
end

---Formats a position for the pack log.
---@param pos Vector
---@return string
local function FormatPosition(pos)
  return string.format("(%.0f, %.0f, %.0f)", pos.x, pos.y, pos.z)
end

local function PerformLeadPack(move, bot, brain, alien, action)
  if alien:GetIsInCombat() or not IsValid(brain.player) then
    return true
  end

  if Shared_GetTime() >= action.expires then

    if kDebugPack and (not brain.lastLeadTimeoutLogTime
        or brain.lastLeadTimeoutLogTime + kLeadLogInterval
        < Shared_GetTime()) then
      brain.lastLeadTimeoutLogTime = Shared_GetTime()
      local origin = alien:GetOrigin()
      local location = GetLocationForPoint(action.targetPos)
      PackLog("%s failed to reach %s in %ss, still at %s (target %s, %sm).",
        alien, location and location:GetName() or "an unknown location",
        string.format("%.0f", kLeadTimeout), FormatPosition(origin),
        FormatPosition(action.targetPos),
        string.format("%.0f", math.sqrt(origin:GetDistanceSquared(action.targetPos))))
    end

    return true
  end

  local pack = brain.pack
  if not pack or pack.leader ~= brain then
    return true
  end

  local origin = alien:GetOrigin()
  if action.startPos and action.startedAt
      and Shared_GetTime() >= action.startedAt + kLeadStallTime
      and origin:GetDistance(action.startPos) < kLeadStallDistance then

    if action.targetKey then
      GetVisitedTargets(pack)[action.targetKey] = true
    end

    return true
  end

  if origin:GetDistanceSquared(action.targetPos) <= kLeadDistanceSqr then
    if action.targetKey then
      GetVisitedTargets(pack)[action.targetKey] = true

      if kDebugPack then
        local location = GetLocationForPoint(action.targetPos)
        PackLog("%s reached %s, the pack moves on.", alien,
          location and location:GetName() or "an unknown location")
      end
    end

    return true
  end

  brain.teamBrain:UnassignBot(bot)
  -- The leader must not carry a frozen view target into the pack either.
  bot:GetMotion():SetDesiredViewTarget()
  action.Move(alien:GetEyePos(), action.targetPos, bot, brain, move)

  if kDebugPack and (not brain.lastLeadMoveLogTime
      or brain.lastLeadMoveLogTime + kLeadLogInterval < Shared_GetTime()) then
    local now = Shared_GetTime()
    brain.lastLeadMoveLogTime = now
    local motion = bot:GetMotion()
    local moveTarget = motion.desiredMoveTarget
    local moveDir = motion.currMoveDir
    local path = motion:GetPath()
    local index = motion:GetPathIndex()
    local pathPoint = path and path[index]
    local unstuckLeft = motion.unstuckUntil and (motion.unstuckUntil - now) or -1
    local flyDelta = motion.lastFlyingPos and
      origin:GetDistance(motion.lastFlyingPos) or -1

    PackLog("%s move diag: op=%s offNav=%s moved=%s tgtSet=%s dist=%sm "
      .. "dir=%s spd=%s it=%s/%s itDist=%s unstuck=%s flyDelta=%s "
      .. "wall=%s ground=%s.",
      alien, tostring(bot.overridePathing), tostring(bot.offNavMesh),
      tostring(brain.hasMoved), tostring(moveTarget ~= nil),
      string.format("%.1f", moveTarget and
        math.sqrt(origin:GetDistanceSquared(moveTarget)) or -1),
      string.format("%.2f", moveDir and moveDir:GetLength() or -1),
      string.format("%.1f", alien:GetVelocityLength()),
      tostring(index), tostring(path and #path or -1),
      string.format("%.1f", pathPoint and origin:GetDistance(pathPoint) or -1),
      string.format("%.1f", unstuckLeft),
      string.format("%.1f", flyDelta),
      tostring(alien.GetIsWallWalking and alien:GetIsWallWalking()),
      tostring(alien.GetIsOnGround and alien:GetIsOnGround()))
  end
end

local function ValidateLeadPack(bot, brain, alien, action)
  if not brain.pack or brain.pack.leader ~= brain
      or not IsValid(brain.player) then
    return false
  end

  if Shared_GetTime() >= action.expires then
    if action.targetKey and (not action.startPos
        or alien:GetOrigin():GetDistance(action.startPos) < kLeadStuckDistance) then
      GetVisitedTargets(brain.pack)[action.targetKey] = true
    end

    return false
  end

  return true
end

function sharedObjectives.MoveWithPack(bot, brain, alien)
  if alien.isHallucination then
    return kNilAction
  end
  local time = Shared_GetTime()

  -- TODO: Initialise lastPackScanTime to remove the extra check.
  if not brain.pack and not brain.packLock and (not brain.lastPackScanTime or
      time + kTimeBetweenPackScans > brain.lastPackScanTime) then
    JoinOrFormPack(brain)
    brain.lastPackScanTime = time
  end

  if brain.pack and (not brain.lastPackScanTime or time + kTimeBetweenPackScans
      > brain.lastPackScanTime) then
    AttemptPackMerge(brain)
    brain.lastPackScanTime = time
  end

  local pack = brain.pack

  if not pack or not IsValid(pack.leader.player) then
    return kNilAction
  end

  -- Leaders have nobody to follow, so they lead. The name stays "MoveWithPack"
  -- to keep the per-lifeform weight wrappers untouched.
  if pack.leader == brain then
    local targetPos, leadSource, targetKey = GetLeadTargetPosition(brain, alien)

    if not targetPos then
      return kNilAction
    end

    local leadOrigin = alien:GetOrigin()

    if kDebugPack and (not brain.lastLeadLogTime
        or brain.lastLeadLogTime + kLeadLogInterval < time) then
      brain.lastLeadLogTime = time
      local location = GetLocationForPoint(targetPos)
      local origin = alien:GetOrigin()
      PackLog("%s leads a pack of %s toward %s [%s] from %s to %s (%sm).",
        alien, GetPackSize(pack),
        location and location:GetName() or "an unknown location", leadSource,
        FormatPosition(origin), FormatPosition(targetPos),
        string.format("%.0f", math.sqrt(origin:GetDistanceSquared(targetPos))))
    end

    -- The weight and perform fields must be filled per lifeform. This is due to
    -- each lifeform having its own priorities and PerformMove function.
    return {
      name = "MoveWithPack",
      perform = PerformLeadPack,
      validate = ValidateLeadPack,
      weight = 1, -- Override per lifeform.

      -- Action metadata.
      Move = GetMoveFunction(GetCurrentLifeform(alien)),
      expires = time + kLeadTimeout,
      startedAt = time,
      targetPos = targetPos, -- Always check validity before use.
      targetKey = targetKey,
      startPos = Vector(leadOrigin.x, leadOrigin.y, leadOrigin.z)
    }
  end

  -- The weight and perform fields must be filled per lifeform. This is due to
  -- each lifeform having its own priorities and PerformMove function.
  return {
    name = "MoveWithPack",
    perform = PerformMoveWithPack,
    validate = ValidateMoveWithPack,
    weight = 1, -- Override per lifeform.

    -- Action metadata.
    leader = pack.leader,
    Move = GetMoveFunction(GetCurrentLifeform(alien)),
    target = pack.leader.player -- Always check validity before use.
  }
end

--------------------------------------------------------------------------------
-- Assault tech points with the pack.
--------------------------------------------------------------------------------
-- Once the pack has grown to adequate size, they should seek to gain map
-- control. Other bots will be running MoveWithPack, this objective is intended
-- only for the pack leader.

local kMaxDistanceToComplete = 5
local kMaxMissingPackMembersForAssault = 1
local kMaxRangeForTechPointAssault = 100

local function PerformAssaultTechPoint(move, bot, brain, alien, action)
  local eyePos = alien:GetEyePos()
  local target = action.target
  local distance = GetDistanceToTouch(eyePos, target)

  if alien:GetIsInCombat() or not target:GetIsAlive()
     or distance < kMaxDistanceToComplete then
    return true
  end

  brain.teamBrain:UnassignBot(bot)
  local engagementPoint = target:GetEngagementPoint()
  local motion = bot:GetMotion()

  motion:SetDesiredViewTarget(target:GetOrigin())
  action.Move(eyePos, engagementPoint, bot, brain, move)
end

local function ValidateAssaultTechPoint(bot, brain, alien, action)
  if not brain.pack or brain.pack.leader ~= brain
      or not IsValid(action.target) or not action.target:GetIsAlive()
      or not IsValid(brain.player) or brain.player:GetIsInCombat() then
    return false
  end

  return true
end

function sharedObjectives.AssaultTechPoint(bot, brain, alien)
  local pack = brain.pack

  if not pack or pack.leader ~= brain
      or GetPackSize(pack)
      < GetMaxPackSize() - kMaxMissingPackMembersForAssault then
    return kNilAction
  end

  -- TODO: Target marine occupied tech points based on memories instead.
  local commandStations = GetEntitiesAliveForTeam("CommandStation",
    GetEnemyTeamNumber(bot:GetTeamNumber()))
  
  if #commandStations == 0 then
    return kNilAction
  end

  local distance, commandStation = GetMinTableEntry(commandStations,
    function(commandStation)
      return select(2, GetTunnelDistanceForAlien(alien, commandStation))
    end)
  
  if distance > kMaxRangeForTechPointAssault then
    return kNilAction
  end
  
  -- The weight and perform fields must be filled per lifeform. This is due to
  -- each lifeform having its own priorities and PerformMove function.
  return {
    name = "AssaultTechPoint",
    perform = PerformAssaultTechPoint,
    weight = 1, -- Override per lifeform.
    validate = ValidateAssaultTechPoint,

    -- Action metadata.
    Move = GetMoveFunction(GetCurrentLifeform(alien)),
    target = commandStation
  }
end

Bishop.debug.FileExit(debug.getinfo(1, "S"))
