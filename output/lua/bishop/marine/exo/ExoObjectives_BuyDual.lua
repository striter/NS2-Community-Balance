Script.Load("lua/TechData.lua")
Script.Load("lua/TechTreeConstants.lua")
Script.Load("lua/bots/BotUtils.lua")

Script.Load("lua/bishop/BishopUtility.lua")
Script.Load("lua/bishop/marine/exo/ExoMovement.lua")

Bishop.debug.FileEntry(debug.getinfo(1, "S"))

local GetDistanceToTouch = GetDistanceToTouch
local GetTime = Shared.GetTime ---@type function
local IsValid = IsValid
local LookupTechData = LookupTechData

local DoMove = Bishop.marine.exo.DoMove
local GetObjectiveWeight = Bishop.marine.exo.GetObjectiveWeight
local Log = Bishop.debug.WeaponsLog

--------------------------------------------------------------------------------
-- Balance values.
--------------------------------------------------------------------------------

local kAttemptDelay = 60 -- Seconds before the next attempt may be considered.
local kHealthFraction = 0.5 -- Fraction below which the Exo stays with the team.
local kMaxAttempts = 2 -- Attempts before the Exo stops looking for a lab.
local kMaxTouchDistance = 60 -- Touch distance a lab may not exceed.
local kStandoffDistance = 3.2 -- Distance from the lab origin to stand at.
local kTimeout = 25 -- Expiry to reconsider objectives.
local kTouchDistance = 2.4 -- Range at which an Exo is close enough to a lab.

--------------------------------------------------------------------------------
-- Constants.
--------------------------------------------------------------------------------

local kDebug = Bishop.debug.weapons
local kNilAction = Bishop.lib.constants.kNilAction
local kObjectiveTypes = Bishop.marine.exo.kObjectiveTypes
local kTechDataCostKey = kTechDataCostKey
local kTechId = kTechId
local kUsePositions = {
  Vector(kStandoffDistance, 0, 0),
  Vector(0, 0, -kStandoffDistance),
  Vector(0, 0, kStandoffDistance),
  Vector(-kStandoffDistance, 0, 0)
}

--------------------------------------------------------------------------------
-- Helper functions.
--------------------------------------------------------------------------------

local function RegisterAttempt(brain)
  brain.dualBuyAttempts = (brain.dualBuyAttempts or 0) + 1
  brain.lastDualBuyTime = GetTime()
end

---Logs one line per change of reason, so a blocked objective does not flood the log.
---@param brain PlayerBrain
---@param exo Exo
---@param reason string
---@param detail string?
local function NoteBlocked(brain, exo, reason, detail)
  if brain.dualBuyBlock == reason then
    return
  end
  brain.dualBuyBlock = reason

  if kDebug then
    Log("%s skipped dual buy: %s%s", exo:GetName(), reason, detail or "")
  end
end

---Takes the side of the lab nearest to the Exo, so retries do not oscillate.
---@param exo Exo
---@param lab Entity
---@return Vector
local function GetUsePosition(exo, lab)
  local coords = lab:GetCoords()
  local origin = lab:GetOrigin()
  local exoOrigin = exo:GetOrigin()
  local bestPosition, bestDistanceSqr

  for _, offset in ipairs(kUsePositions) do
    local position = origin + coords:TransformVector(offset)
    local distanceSqr = exoOrigin:GetDistanceSquared(position)

    if not bestDistanceSqr or distanceSqr < bestDistanceSqr then
      bestPosition, bestDistanceSqr = position, distanceSqr
    end
  end

  return bestPosition
end

---@param senses BrainSenses
---@param exo Exo
---@return Entity?
local function GetNearestUsableLab(senses, exo)
  local bestLab, bestDistance

  for _, lab in ipairs(senses:Get("ent_protoLabs_built") or {}) do
    if IsValid(lab) and lab:GetIsPowered() then
      local distance = GetDistanceToTouch(exo, lab)

      if distance <= kMaxTouchDistance and (not bestDistance
          or distance < bestDistance) then
        bestLab, bestDistance = lab, distance
      end
    end
  end

  return bestLab
end

--------------------------------------------------------------------------------
-- Take an Exo to a prototype lab to fill its free arm.
--------------------------------------------------------------------------------

---@param move Move
---@param bot Bot
---@param brain PlayerBrain
---@param exo Exo
---@param action ActionBuy
---@return boolean?
local function PerformBuyDual(move, bot, brain, exo, action)
  local lab = action.building

  if GetTime() >= action.expires or not IsValid(lab)
      or not lab:GetIsAlive() then
    if kDebug then
      Log("%s gave up on buying %s", exo:GetName(), kTechId[action.techId])
    end
    RegisterAttempt(brain)
    brain:InterruptCurrentGoalAction()
    return true
  end

  if not action.usePosition then
    action.usePosition = GetUsePosition(exo, lab)

    if kDebug then
      Log("%s moving to buy %s", exo:GetName(), kTechId[action.techId])
    end
  end

  if GetDistanceToTouch(exo, lab) > kTouchDistance then
    DoMove(exo:GetOrigin(), action.usePosition, bot, brain, move)
    return
  end

  local motion = bot:GetMotion()
  motion:SetDesiredMoveTarget()
  motion:SetDesiredViewTarget(lab:GetEngagementPoint())

  if kDebug then
    Log("%s reached the lab to buy %s", exo:GetName(), kTechId[action.techId])
  end

  RegisterAttempt(brain)
  local exoName = exo:GetName()
  exo:ProcessBuyAction({action.techId})

  -- The purchase replaces the Exo entity, so only the new one may be touched.
  local newExo = bot:GetPlayer()
  if newExo then
    newExo.botBrain = brain
  end

  if kDebug then
    Log("%s bought %s: replaced=%s layout=%s", exoName, kTechId[action.techId],
      tostring(newExo ~= exo), newExo and tostring(newExo.layout) or "gone")
  end

  return true
end

---@param bot Bot
---@param brain PlayerBrain
---@param exo Exo
---@param action ActionBuy
---@return boolean
local function ValidateBuyDual(bot, brain, exo, action)
  local lab = action.building
  return IsValid(lab) and lab:GetIsAlive() and lab:GetIsPowered()
    and not exo:GetIsInCombat()
end

---@param bot Bot
---@param brain PlayerBrain
---@param exo Exo
---@return Action
function Bishop.marine.exo.objectives.BuyDual(bot, brain, exo)
  local techId = GetExoUpgradeTechId(exo)

  if not techId then
    NoteBlocked(brain, exo, "no upgrade tech",
      string.format(" (layout %s)", tostring(exo.layout)))
    return kNilAction
  end
  if exo:GetIsInCombat() then
    NoteBlocked(brain, exo, "in combat")
    return kNilAction
  end

  local attempts = brain.dualBuyAttempts or 0
  if attempts >= kMaxAttempts then
    NoteBlocked(brain, exo, "attempts spent", string.format(" (%d)", attempts))
    return kNilAction
  end

  local readyAt = (brain.lastDualBuyTime or 0) + kAttemptDelay
  if GetTime() < readyAt then
    NoteBlocked(brain, exo, "cooldown",
      string.format(" (%.0fs)", readyAt - GetTime()))
    return kNilAction
  end

  local senses = brain:GetSenses()
  local healthFraction = senses:Get("healthFraction") or 1
  if healthFraction < kHealthFraction then
    NoteBlocked(brain, exo, "low health", string.format(" (%.2f)", healthFraction))
    return kNilAction
  end

  local techTree = GetTechTree(exo:GetTeamNumber())
  if not techTree or not techTree:GetTechAvailable(techId) then
    NoteBlocked(brain, exo, "tech unavailable",
      string.format(" (%s)", kTechId[techId]))
    return kNilAction
  end

  local resources = exo:GetResources()
  local cost = LookupTechData(techId, kTechDataCostKey) or 0
  if resources < cost then
    NoteBlocked(brain, exo, "not enough resources",
      string.format(" (%.1f/%.1f)", resources, cost))
    return kNilAction
  end

  local lab = GetNearestUsableLab(senses, exo)
  if not lab then
    local labs = senses:Get("ent_protoLabs_built") or {}
    NoteBlocked(brain, exo, "no lab in range",
      string.format(" (%dm, %d built)", kMaxTouchDistance, #labs))
    return kNilAction
  end

  brain.dualBuyBlock = nil

  return {
    name = "BuyDual",
    perform = PerformBuyDual,
    validate = ValidateBuyDual,
    weight = GetObjectiveWeight(kObjectiveTypes.BuyDual),

    -- Objective metadata.
    building = lab,
    expires = GetTime() + kTimeout,
    techId = techId
  }
end

Bishop.debug.FileExit(debug.getinfo(1, "S"))
