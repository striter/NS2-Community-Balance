Shared.LinkClassToMap("ReadyRoomPlayer", ReadyRoomPlayer.kMapName, {cheerIndex = "integer (0 to 3)", cheerYaw = "float"})

local kCheerMoveBuffer = 0.5
local kHeavyTransformChance = 0.001
local kCheerInputCooldown = 0.5

local baseOnCreate = ReadyRoomPlayer.OnCreate
function ReadyRoomPlayer:OnCreate()
    self.cheerIndex = 0
    self.cheerYaw = 0
    baseOnCreate(self)
end

function ReadyRoomPlayer:OnUpdateAnimationInput(modelMixin)
    Player.OnUpdateAnimationInput(self, modelMixin)
    local cheer = self.cheerIndex or 0
    if cheer > 0 then
        modelMixin:SetAnimationInput("move", "idle")
        modelMixin:SetAnimationInput("cheer", "cheer" .. cheer)
    else
        modelMixin:SetAnimationInput("cheer", "none")
    end
end

function ReadyRoomPlayer:AdjustMove(input)
    input = Player.AdjustMove(self, input)
    if (self.cheerIndex or 0) > 0 then
        if Server and input.move:GetLength() > 0 and Shared.GetTime() >= (self.cheerStartTime or 0) + kCheerMoveBuffer then
            self:EndCheer()
            return input
        end
        input.move:Scale(0)
    end
    return input
end

function ReadyRoomPlayer:GetDesiredAngles(deltaTime)
    local desiredAngles = Player.GetDesiredAngles(self, deltaTime)
    if (self.cheerIndex or 0) > 0 and self.cheerYaw then
        desiredAngles.yaw = self.cheerYaw
    end
    return desiredAngles
end

if not Server then return end
    
local function SetThirdPerson(self,enabled)
    self.isThirdPerson = enabled
    self:SetIsThirdPerson(enabled and (self.estimateScale or 2) or 0)
end

local function SwitchScale(self,estimateScale)
    local reset =  self.estimateScale == estimateScale
    self.estimateScale = reset and 1 or estimateScale
    SetThirdPerson(self,self.isThirdPerson)
    Player.SetScale(self,self.estimateScale)
end

local function SwitchThirdPerson(self)
    SetThirdPerson(self,not self.isThirdPerson)
end

function ReadyRoomPlayer:PlayCheer(index)
    index = Clamp(index, 1, 3)
    self.cheerYaw = self:GetAngles().yaw
    self.cheerIndex = index
    self.cheerLast = index
    self.cheerStartTime = Shared.GetTime()
    self.cheerEndTime = Shared.GetTime() + 3
    if not self.isThirdPerson then
        self.cheerCamera = true
        SetThirdPerson(self,true)
    end
end

function ReadyRoomPlayer:EndCheer()
    self.cheerIndex = 0
    if self.cheerCamera then
        self.cheerCamera = nil
        SetThirdPerson(self,false)
    end
end

local baseHandleButtons = ReadyRoomPlayer.HandleButtons
function ReadyRoomPlayer:HandleButtons(input)
    baseHandleButtons(self,input)
    if (self.cheerIndex or 0) > 0 and Shared.GetTime() >= (self.cheerEndTime or 0) then
        self:EndCheer()
    end

    if not self.scalePressed and bit.band(input.commands, Move.Weapon1 + Move.Weapon2 + Move.Weapon3 + Move.Reload) ~= 0 then
        self.scalePressed=true
        if bit.band(input.commands,Move.Weapon1) ~= 0 then
            SwitchScale(self,0.3)
        end
        
        if bit.band(input.commands,Move.Weapon2) ~= 0 then
            SwitchScale(self,2)
        end

        if bit.band(input.commands,Move.Weapon3) ~= 0 then
            SwitchScale(self,3)
        end

        if bit.band(input.commands,Move.Reload) ~= 0 and (self.cheerIndex or 0) == 0 then
            SwitchThirdPerson(self)
        end

    else
        self.scalePressed=false
    end

    if not self.cheerPressed and bit.band(input.commands, Move.ToggleFlashlight) ~= 0 then
        self.cheerPressed = true
        if Shared.GetTime() >= (self.cheerInputTime or 0) + kCheerInputCooldown then
            self.cheerInputTime = Shared.GetTime()
            local index = math.random(1, 3)
            if index == (self.cheerLast or 0) then
                index = index % 3 + 1
            end
            if not self:isa("ReadyRoomHeavy") and math.random() < kHeavyTransformChance then
                local heavy = self:Replace(ReadyRoomHeavy.kMapName, self:GetTeamNumber())
                heavy:PlayCheer(index)
                return
            end
            self:PlayCheer(index)
        end
    elseif bit.band(input.commands, Move.ToggleFlashlight) == 0 then
        self.cheerPressed = false
    end
    
end