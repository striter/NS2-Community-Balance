Script.Load("lua/TechData.lua")
Script.Load("lua/TechTreeConstants.lua")
Script.Load("lua/Utility.lua")
Script.Load("lua/bots/BotUtils.lua")

Script.Load("lua/bishop/BishopUtility.lua")
Script.Load("lua/bishop/marine/soldier/Weapons.lua")

Bishop.debug.FileEntry(debug.getinfo(1, "S"))

local GetDistanceToTouch = GetDistanceToTouch
local GetTime = Shared.GetTime ---@type function
local IsValid = IsValid
local LookupTechData = LookupTechData
local random = math.random

local DoMove = Bishop.marine.DoMove
local GetObjectiveWeight = Bishop.marine.GetObjectiveWeight
local GetRequiredWeapon = Bishop.marine.soldier.weapons.GetRequiredWeapon
local Log = Bishop.debug.WeaponsLog

local kAbundantRes = 60 -- Expendable resources regardless of desired weapon.
local kRailgunProbability = 0.15 -- Probability to pick Railgun over Minigun.
local kNoteRepeat = 15 -- Seconds before the same note may be logged again.

local kBuildingSenses = {
  [kTechId.Shotgun] = "ent_armory_nearestBuilt",
  [kTechId.HeavyMachineGun] = "ent_advArmory_nearestBuilt",
  [kTechId.GrenadeLauncher] = "ent_advArmory_nearestBuilt",
  [kTechId.Flamethrower] = "ent_advArmory_nearestBuilt",
  [kTechId.DualMinigunExosuit] = "ent_protoLab_nearestBuilt",
  [kTechId.ClawMinigunExosuit] = "ent_protoLab_nearestBuilt",
  [kTechId.ClawRailgunExosuit] = "ent_protoLab_nearestBuilt",
}
local kDebug = Bishop.debug.weapons
local kNilAction = Bishop.lib.constants.kNilAction
local kObjectiveTypes = Bishop.marine.kObjectiveTypes
local kTechDataCostKey = kTechDataCostKey
local kTechId = kTechId
-- Marines always buy the claw layout; the dual layout is an upgrade bought from
-- the prototype lab once the exo exists and DualWeaponTech is researched.
local kClawLayouts = {
  [kTechId.DualMinigunExosuit] = kTechId.ClawMinigunExosuit,
  [kTechId.DualRailgunExosuit] = kTechId.ClawRailgunExosuit,
}
local kRailgunLayouts = {
  [kTechId.ClawMinigunExosuit] = kTechId.ClawRailgunExosuit,
  [kTechId.DualMinigunExosuit] = kTechId.DualRailgunExosuit,
}
local kMinigunLayouts = {
  [kTechId.ClawRailgunExosuit] = kTechId.ClawMinigunExosuit,
  [kTechId.DualRailgunExosuit] = kTechId.DualMinigunExosuit,
}
local kExoLayouts = {
  [kTechId.ClawMinigunExosuit] = true,
  [kTechId.ClawRailgunExosuit] = true,
  [kTechId.DualMinigunExosuit] = true,
  [kTechId.DualRailgunExosuit] = true,
}
local kUseDistance = 1.35
local kUsePositions = {
  Vector(kUseDistance, 0, 0),
  Vector(0, 0, -kUseDistance),
  Vector(0, 0, kUseDistance),
  Vector(-kUseDistance, 0, 0)
}

---Logs one line per change of reason, so a blocked purchase does not flood the log.
---@param brain PlayerBrain
---@param marine Player
---@param reason string
---@param detail string?
local function NoteBlocked(brain, marine, reason, detail)
  if not kDebug then
    return
  end

  local time = GetTime()
  if brain.weaponBuyBlock == reason
      and time - (brain.weaponBuyNoteTime or 0) < kNoteRepeat then
    return
  end
  brain.weaponBuyBlock = reason
  brain.weaponBuyNoteTime = time

  if kDebug then
    Log("%s skipped weapon buy: %s%s", marine:GetName(), reason, detail or "")
  end
end

---Periodic note taken while the objective is considered, so an empty log can be
---told apart from a purchase that keeps being refused.
---@param brain PlayerBrain
---@param marine Player
---@param purchase TechId
---@param resources number
local function NoteConsidered(brain, marine, purchase, resources)
  if not kDebug then
    return
  end

  local time = GetTime()
  if brain.weaponBuyHeartbeat and time - brain.weaponBuyHeartbeat < kNoteRepeat then
    return
  end
  brain.weaponBuyHeartbeat = time

  if kDebug then
    Log("%s considering weapon buy: want %s, res %s", marine:GetName(),
      kTechId[purchase], string.format("%.1f", resources))
  end
end

---Sends a marine to purchase a weapon.
---@param move Move
---@param bot Bot
---@param brain MarineBrain
---@param marine Player
---@param action ActionBuy
---@return boolean?
local function PerformBuyWeapon(move, bot, brain, marine, action)
  local building = action.building
  local touchDistance = GetDistanceToTouch(marine, building) + 0.1

  if not action.usePosition then
    local useIndex = random(1, #kUsePositions)
    action.usePosition = building:GetOrigin()
      + building:GetCoords():TransformVector(kUsePositions[useIndex])

    if kDebug then
      Log("%s moving to buy %s", marine:GetName(), kTechId[action.techId])
    end
  end

  ---GetUseMaxRange() is specific to Armory and PrototypeLab.
  ---@diagnostic disable-next-line: undefined-field
  if touchDistance >= building:GetUseMaxRange() - 0.1 then
    DoMove(marine:GetOrigin(), action.usePosition, bot, brain, move, true)
  else
    local motion = bot:GetMotion()
    motion:SetDesiredMoveTarget()
    motion:SetDesiredViewTarget(building:GetEngagementPoint())

    -- ProcessBuyAction only plays a sound when it refuses, so the resource delta
    -- and the held weapon are what show whether the purchase actually happened.
    -- An exo purchase also replaces the player entity.
    local marineName = marine:GetName()
    local resourcesBefore = marine:GetResources()
    marine:ProcessBuyAction({action.techId})
    bot.desiredWeapon = kTechId.None

    if kDebug then
      local buyer = bot:GetPlayer() or marine
      local held = IsValid(buyer) and buyer:GetWeaponInHUDSlot(1)
      Log("%s bought %s: res %s -> %s, replaced=%s, brainOnNew=%s, holding %s",
        marineName, kTechId[action.techId], string.format("%.1f", resourcesBefore),
        string.format("%.1f", IsValid(buyer) and buyer:GetResources() or -1),
        tostring(buyer ~= marine),
        tostring(IsValid(buyer) and buyer.botBrain ~= nil),
        held and kTechId[held:GetTechId()] or "none")
    end

    return true
  end
end

---Abandons buy action if the building was destroyed.
---@param bot Bot
---@param brain MarineBrain
---@param marine Player
---@param action ActionBuy
---@return boolean
local function ValidateBuyWeapon(bot, brain, marine, action)
  if not IsValid(action.building) or not action.building:GetIsAlive() then
    if kDebug then
      Log("%s dropped buy of %s: building gone", marine:GetName(),
        kTechId[action.techId])
    end
    return false
  end
  return true
end

---Handles decision-making for weapon purchases.
---@param bot Bot
---@param brain MarineBrain
---@param marine Player
---@return Action
function Bishop.marine.soldier.objectives.BuyWeapon(bot, brain, marine)
  do
    local currentWeapon = marine:GetWeaponInHUDSlot(1)
    if currentWeapon and currentWeapon:GetTechId() ~= kTechId.Rifle then
      return kNilAction
    end
  end

  if bot.desiredWeapon == nil or bot.desiredWeapon == kTechId.None then
    bot.desiredWeapon = GetRequiredWeapon()
    if kDebug then
      Log("%s wants to buy %s.", marine:GetName(), kTechId[bot.desiredWeapon])
    end
  end

  local purchase = kClawLayouts[bot.desiredWeapon] or bot.desiredWeapon
  local senses = brain:GetSenses()
  local senseKey = kBuildingSenses[purchase]
  if not senseKey then
    NoteBlocked(brain, marine, "no building sense for tech",
      string.format(" (%s)", kTechId[purchase]))
    return kNilAction
  end

  local building = senses:Get(senseKey).entity
  local resources = marine:GetResources()
  local techTree = GetTechTree(marine:GetTeamNumber())
  NoteConsidered(brain, marine, purchase, resources)

  -- Rather than hoarding resources for a tech that isn't unlocked, fall back to
  -- a shotgun for the team.
  local fallbackAt = kAbundantRes - bot.buyTemptation
  if purchase ~= kTechId.Shotgun
      and resources >= fallbackAt then

    local techUnlocked = techTree
        and techTree:GetTechAvailable(purchase)

    if not building or not techUnlocked then
      purchase = kTechId.Shotgun
      building = senses:Get(kBuildingSenses[purchase]).entity
    end
  end

  if kRailgunLayouts[purchase] and random() <= kRailgunProbability then
    purchase = kRailgunLayouts[purchase]
  end

  -- The railgun layout also requires CannonPrototypeLab.
  if kMinigunLayouts[purchase] and techTree
      and not techTree:GetHasTech(kTechId.CannonPrototypeLab, true) then
    purchase = kMinigunLayouts[purchase]
  end

  -- If jetpacks are unlocked then the marine should also take into account a
  -- mandatory jetpack purchase with their weapon.
  local jetpackOffset = 0
  if not kExoLayouts[purchase]
      and techTree and techTree:GetHasTech(kTechId.JetpackTech, true)
      and not marine:isa("JetpackMarine")
      and not Bishop.settings.marine.jetpackLmg then
    jetpackOffset = LookupTechData(kTechId.Jetpack, kTechDataCostKey)
  end

  if not building then
    NoteBlocked(brain, marine, "no building", string.format(
      " (%s, %d armory, %d adv armory)", kTechId[purchase],
      #(senses:Get("ent_armories_built") or {}),
      #(senses:Get("ent_advArmories_built") or {})))
    return kNilAction
  end

  if not techTree then
    NoteBlocked(brain, marine, "no tech tree", string.format(" (%s)", kTechId[purchase]))
    return kNilAction
  end

  if not techTree:GetTechAvailable(purchase) then
    NoteBlocked(brain, marine, "tech unavailable", string.format(
      " (%s, %d adv armory)", kTechId[purchase],
      #(senses:Get("ent_advArmories_built") or {})))
    return kNilAction
  end

  local cost = LookupTechData(purchase, kTechDataCostKey) + jetpackOffset
  if resources < cost then
    NoteBlocked(brain, marine, "not enough resources", string.format(
      " (%s %.1f/%.1f, fallback at %.0f)", kTechId[purchase], resources, cost,
      fallbackAt))
    return kNilAction
  end

  brain.weaponBuyBlock = nil

  return {
    name = "BuyWeapon",
    weight = GetObjectiveWeight(kObjectiveTypes.BuyWeapon),
    perform = PerformBuyWeapon,
    validate = ValidateBuyWeapon,

    building = building,
    techId = purchase
  }
end

Bishop.debug.FileExit(debug.getinfo(1, "S"))
