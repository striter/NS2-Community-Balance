Script.Load("lua/NetworkMessages_Server.lua")
Script.Load("lua/TechTreeConstants.lua")
Script.Load("lua/VoiceOver.lua")

Bishop.debug.FileEntry(debug.getinfo(1, "S"))

local CreateVoiceMessage = CreateVoiceMessage
local kTechId = kTechId
local kVoiceId = kVoiceId

--------------------------------------------------------------------------------
-- Initialize Bishop's Skulk variables on brain creation.
--------------------------------------------------------------------------------

local function SkulkBrain_Initialize(self)
  self.nextBunnyhopTime = 0
  self.nextLeapTime = 0
  self.nextVentJumpTime = 0
end

Shine.Hook.SetupClassHook("SkulkBrain", "Initialize", "BishopSkulkBrainInit",
  "PassivePost")
Shine.Hook.Add("BishopSkulkBrainInit", "BishopSBIHook", SkulkBrain_Initialize)

--------------------------------------------------------------------------------
-- Drop a Nutrient Mist request right before the Skulk brain is dumped.
--------------------------------------------------------------------------------
-- The brain is about to be deleted by PlayerBrain:Update() due to a lifeform
-- mismatch.

local function SkulkBrain_UpdatePre(self, bot)
  local skulk = bot:GetPlayer()
  self.hasMoved = false

  if skulk and skulk:isa("Embryo")
      and (skulk.gestationTypeTechId == kTechId.Onos
        or skulk.gestationTypeTechId == kTechId.Fade) then
    CreateVoiceMessage(skulk, kVoiceId.AlienRequestMist)
  end
end

Shine.Hook.SetupClassHook("SkulkBrain", "Update", "BishopSkulkBrainUpdatePre",
  "PassivePre")
Shine.Hook.Add("BishopSkulkBrainUpdatePre", "BishopSBUPHook",
  SkulkBrain_UpdatePre)

local kSkulkGoalLogBudget = 12
local kSkulkGoalLogInterval = 15

local function SkulkBrain_UpdatePost(self, bot)
  if not Bishop.debug.goal then
    return
  end

  local goalName = self.goalAction and self.goalAction.name or "-"
  local time = Shared.GetTime()

  if goalName == self.bishopGoalLogName
      and (not self.bishopGoalLogTime
        or self.bishopGoalLogTime + kSkulkGoalLogInterval > time
        or (self.bishopGoalLogBudget or 0) <= 0) then
    return
  end

  self.bishopGoalLogName = goalName
  self.bishopGoalLogTime = time
  self.bishopGoalLogBudget = (self.bishopGoalLogBudget or kSkulkGoalLogBudget) - 1

  local skulk = bot:GetPlayer()

  if not IsValid(skulk) then
    return
  end

  local origin = skulk:GetOrigin()
  local inCombat = HasMixin(skulk, "Combat") and skulk:GetIsInCombat()

  Bishop.debug.GoalLog("%s skulk goal %s at (%s, %s, %s) combat=%s",
    skulk:GetName(), goalName,
    string.format("%.0f", origin.x), string.format("%.0f", origin.y),
    string.format("%.0f", origin.z), tostring(inCombat))
end

Shine.Hook.SetupClassHook("SkulkBrain", "Update", "BishopSkulkBrainUpdatePost",
  "PassivePost")
Shine.Hook.Add("BishopSkulkBrainUpdatePost", "BishopSBUPostHook",
  SkulkBrain_UpdatePost)

Bishop.debug.FileExit(debug.getinfo(1, "S"))
