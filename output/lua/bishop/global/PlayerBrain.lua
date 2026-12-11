Script.Load("lua/bishop/BishopUtility.lua")

Bishop.debug.FileEntry(debug.getinfo(1, "S"))

---@class PlayerBrain

local kGoalWatchBudget = 16

local function GetBrainName(brain, bot)
  local player = brain.player or (bot and bot:GetPlayer())
  return IsValid(player) and player:GetName() or "?"
end

local function GetGoalName(action)
  return action and action.name or "-"
end

local function GetCallSite(level)
  local info = debug.getinfo(level, "nSl")
  if info == nil then
    return "?"
  end

  local source = info.short_src or "?"
  return (source:match("lua[/\\].*$") or source) .. ":" .. tostring(info.currentline or -1)
end

local baseInterrupt = PlayerBrain.InterruptCurrentGoalAction

function PlayerBrain:InterruptCurrentGoalAction()
  if Bishop.debug.goal and self.goalAction ~= nil
      and self.goalWatchBudget and self.goalWatchBudget > 0 then
    self.goalWatchBudget = self.goalWatchBudget - 1
    Bishop.debug.GoalLog("%s interrupt %s by %s", GetBrainName(self, nil),
      GetGoalName(self.goalAction), GetCallSite(2))
  end

  baseInterrupt(self)
end

local baseUpdate = PlayerBrain.Update

function PlayerBrain:Update(bot, move, player)
  if bot.goalWatchBrain ~= self then
    bot.goalWatchBrain = self
    self.goalWatchBudget = kGoalWatchBudget
    if Bishop.debug.goal then
      Bishop.debug.GoalLog("%s fresh brain.", GetBrainName(self, bot))
    end
  end

  local watching = Bishop.debug.goal and self.goalWatchBudget > 0
  local before = nil
  local wasValidated = false
  local lastObjective = 0
  if watching then
    before = self.goalAction
    wasValidated = before ~= nil and before.validate ~= nil
    lastObjective = self.lastObjectiveUpdateTime or 0
  end

  local result = baseUpdate(self, bot, move, player)
  if not watching then
    return result
  end

  local after = self.goalAction
  if before ~= after then
    self.goalWatchBudget = self.goalWatchBudget - 1
    local watched = bot:GetPlayer()
    local inCombat = watched ~= nil and HasMixin(watched, "Combat")
      and watched:GetIsInCombat()
    Bishop.debug.GoalLog("%s goal %s->%s same=%s validated=%s last=%s age=%s ret=%s combat=%s",
      GetBrainName(self, bot), GetGoalName(before), GetGoalName(after),
      tostring(before ~= nil and after ~= nil and before.name == after.name),
      tostring(wasValidated), tostring(self.lastGoalActionType),
      string.format("%.2f", Shared.GetTime() - lastObjective), tostring(result),
      tostring(inCombat))
  end

  return result
end

Bishop.debug.FileExit(debug.getinfo(1, "S"))
