class 'ReadyRoomHeavy' (ReadyRoomPlayer)

ReadyRoomHeavy.kMapName = "ready_room_heavy"

ReadyRoomHeavy.kModelName = PrecacheAsset("models/marine/heavy/heavymarine.model")
ReadyRoomHeavy.kAnimationGraph = PrecacheAsset("models/marine/heavy/heavymarine.animation_graph")

local kDanceSound = PrecacheAsset("sound/ns2plus.fev/heavy/dance")
local kDanceSoundDuration = 71.463
local kDanceEndBuffer = 0.5
local kDanceSoundRange = 10

ReadyRoomHeavy.kWalkMaxSpeed = 2

local networkVars = { }

function ReadyRoomHeavy:GetVariantModel()
    return ReadyRoomHeavy.kModelName
end

function ReadyRoomHeavy:GetAnimationGraph()
    return ReadyRoomHeavy.kAnimationGraph
end

function ReadyRoomHeavy:OnCreate()
    ReadyRoomPlayer.OnCreate(self)
    self.danceSoundId = Entity.invalidId
    self:SetModel(ReadyRoomHeavy.kModelName, ReadyRoomHeavy.kAnimationGraph)
end

function ReadyRoomHeavy:GetCanJump()
    return false
end

function ReadyRoomHeavy:GetCanCrouch()
    return false
end

function ReadyRoomHeavy:GetMaxSpeed(possible)
    return ReadyRoomHeavy.kWalkMaxSpeed
end

function ReadyRoomHeavy:GetAcceleration()
    return Player.GetAcceleration(self) * Player.kWalkMaxSpeed / ReadyRoomHeavy.kWalkMaxSpeed
end

function ReadyRoomHeavy:OnUpdateAnimationInput(modelMixin)
    ReadyRoomPlayer.OnUpdateAnimationInput(self, modelMixin)
    if (self.cheerIndex or 0) > 0 then
        modelMixin:SetAnimationInput("move", "dance")
    elseif not self:GetIsOnGround() and not self:GetIsOnLadder() then
        modelMixin:SetAnimationInput("move", "jump")
    end
end

if Server then

    local basePlayCheer = ReadyRoomPlayer.PlayCheer

    local function GetDanceSound(self)
        if (self.danceSoundId or Entity.invalidId) ~= Entity.invalidId then
            return Shared.GetEntity(self.danceSoundId)
        end
    end

    function ReadyRoomHeavy:StopDanceSound()
        local musicEntity = GetDanceSound(self)
        if musicEntity and musicEntity.Stop then
            musicEntity:Stop()
        end
    end

    function ReadyRoomHeavy:DestroyDanceSound()
        local musicEntity = GetDanceSound(self)
        if musicEntity then
            self:StopDanceSound()
            if not musicEntity:GetIsDestroyed() then
                DestroyEntity(musicEntity)
            end
        end
        self.danceSoundId = Entity.invalidId
    end

    function ReadyRoomHeavy:OnDestroy()
        self:DestroyDanceSound()
        ReadyRoomPlayer.OnDestroy(self)
    end

    function ReadyRoomHeavy:EndCheer()
        ReadyRoomPlayer.EndCheer(self)
        self:StopDanceSound()
    end

    function ReadyRoomHeavy:PlayCheer(index)
        if (self.cheerIndex or 0) > 0 then
            self:EndCheer()
            return
        end
        basePlayCheer(self, index)
        self.cheerEndTime = Shared.GetTime() + kDanceSoundDuration + kDanceEndBuffer
        self:StopDanceSound()
        local music = StartSoundEffectOnEntity(kDanceSound, self, 1)
        music:SetRelevancyDistance(kDanceSoundRange)
        self.danceSoundId = music:GetId()
    end

end

if Client then

    function ReadyRoomHeavy:UpdateClientEffects(deltaTime, isLocal)
        Player.UpdateClientEffects(self, deltaTime, isLocal)
        if self:GetPlayFootsteps() then
            local velocityLength = self:GetVelocityLength()
            local footstepInterval = 0.68 - Clamp(velocityLength / Player.kWalkMaxSpeed, 0, 1) * 0.16
            if not self.timeOfLastHeavyFootstep or Shared.GetTime() > self.timeOfLastHeavyFootstep + footstepInterval then
                self:TriggerFootstep()
                self.timeOfLastHeavyFootstep = Shared.GetTime()
            end
        end
    end

end

Shared.LinkClassToMap("ReadyRoomHeavy", ReadyRoomHeavy.kMapName, networkVars)
