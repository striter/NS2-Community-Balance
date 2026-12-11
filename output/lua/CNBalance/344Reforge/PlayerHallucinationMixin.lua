-- ======= Copyright (c) 2003-2013, Unknown Worlds Entertainment, Inc. All rights reserved. =======
--
-- lua\PlayerHallucinationMixin.lua
--
--    Created by:   Andreas Urwalek (andi@unknownworlds.com)
--
-- ========= For more information, visit us at http://www.unknownworlds.com =====================

-- Server only
if not Server then return end

Script.Load("lua/bots/Bot.lua")

PlayerHallucinationMixin = CreateMixin(PlayerHallucinationMixin)
PlayerHallucinationMixin.type = "PlayerHallucination"

PlayerHallucinationMixin.overrideFunctions =
{
    "GetIsAllowedToBuy",
}

function PlayerHallucinationMixin:ModifyHealingDone(health)
    return 0
end

function PlayerHallucinationMixin:GetIsAllowedToBuy()
    return false
end

function PlayerHallucinationMixin:ComputeDamageAttackerOverrideMixin(attacker, damage, damageType, doer, hitPoint, overshieldDamage)
    return 0, 0
end

function PlayerHallucinationMixin:ModifyDamageTaken(damageTable, attacker, doer, damageType, hitPoint)

    local multiplier = 8

    if self:isa("Skulk") then
        multiplier = 6

    elseif self:isa("Fade") then
        multiplier = 12

    elseif self:isa("Onos") then
        multiplier = 16
    end

    damageTable.damage = damageTable.damage * multiplier

end

function PlayerHallucinationMixin:OnUpdate(deltaTime)

    if not self:GetIsAlive() then
        return
    end

    -- generate moves for the hallucination server side
    if not self.brain then

        if self:isa("Skulk") then
            self.brain = SkulkBrain()

        elseif self:isa("Gorge") then
            self.brain = GorgeBrain()

        elseif self:isa("Lerk") then
            self.brain = LerkBrain()

        elseif self:isa("Fade") then
            self.brain = FadeBrain()

        elseif self:isa("Onos") then
            self.brain = OnosBrain()
        end

        self.brain:Initialize()

        -- Build 344 and build 345 ship the same BrainSenses, and neither of them has SetTeamNumber or
        -- SetParentSenses - only bishop/global/BrainSenses.lua adds them (L31 and L36).  The hallucination brain
        -- needs that team wiring to see anything at all, so it is applied when present.  It used to be applied
        -- unconditionally from a post hook, which threw "attempt to call method 'SetTeamNumber'" on the first
        -- update of every hallucination whenever bishop was not loaded (no Shine, or Bishop.json switched off).
        local senses = self.brain.GetSenses and self.brain:GetSenses()
        if senses then
            if senses.SetTeamNumber then
                senses:SetTeamNumber(self:GetTeamNumber())
            end
            if senses.SetParentSenses then
                local teamBrain = GetTeamBrain(self:GetTeamNumber())
                if teamBrain and teamBrain.GetSenses then
                    senses:SetParentSenses(teamBrain:GetSenses())
                end
            end
        end

    end

    local move = Move()
    self:GetMotion():SetDesiredViewTarget(nil)
    self.brain:Update(self, move)

    local viewDir, moveDir, doJump = self:GetMotion():OnGenerateMove(self)

    move.yaw = GetYawFromVector(viewDir) - self:GetBaseViewAngles().yaw
    move.pitch = GetPitchFromVector(viewDir)

    moveDir.y = 0
    moveDir = moveDir:GetUnit()
    local zAxis = Vector(viewDir.x, 0, viewDir.z):GetUnit()
    local xAxis = zAxis:CrossProduct(Vector(0, -1, 0))
    local moveX = moveDir:DotProduct(xAxis)
    local moveZ = moveDir:DotProduct(zAxis)

    if moveX ~= 0 then
        moveX = GetSign(moveX)
    end

    if moveZ ~= 0 then
        moveZ = GetSign(moveZ)
    end

    move.move = Vector(moveX, 0, moveZ)

    if doJump then
        move.commands = AddMoveCommand(move.commands, Move.Jump)
    end

    move.time = deltaTime

    -- do with that move now what a real player would do
    self:OnProcessMove(move)

    UpdateHallucinationLifeTime(self)

end

function PlayerHallucinationMixin:GetPlayer()
    return self
end

--------------------------------------------------------------------------------
-- Prevent all cases of Hallucinations sending chat messages.
--------------------------------------------------------------------------------

function PlayerHallucinationMixin:SendTeamMessage()
end

--Copy for the botbrain essential methods from the playerbot metatable
PlayerHallucinationMixin.GetMotion = PlayerBot.GetMotion
PlayerHallucinationMixin.GetPlayerOrder = PlayerBot.GetPlayerOrder
PlayerHallucinationMixin.GivePlayerOrder = PlayerBot.GivePlayerOrder
PlayerHallucinationMixin.GetPlayerHasOrder = PlayerBot.GetPlayerHasOrder
PlayerHallucinationMixin.GetBotCanSeeTarget = PlayerBot.GetBotCanSeeTarget
