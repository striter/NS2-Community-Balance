Script.Load("lua/Marine.lua")
Script.Load("lua/Combat/Heavy.lua")

class 'HeavyMarine' (Marine)

HeavyMarine.kMapName = "heavymarine"

HeavyMarine.kModelName = PrecacheAsset("models/marine/heavy/heavymarine.model")
HeavyMarine.kAnimationGraph = PrecacheAsset("models/marine/heavy/heavymarine.animation_graph")

HeavyMarine.kHealth = 240
HeavyMarine.kBaseArmor = 150

HeavyMarine.kWalkMaxSpeed = 2
HeavyMarine.kScale = 1.2
HeavyMarine.kHealth = kHeavyMarineHealth
HeavyMarine.kBaseArmor = kHeavyMarineArmor
HeavyMarine.kArmorPerUpgradeLevel = kHeavyMarineArmorPerUpgradeLevel

function HeavyMarine:GetArmorAmount(armorLevels)

    if not armorLevels then
    
        armorLevels = 0
    
        if GetHasTech(self, kTechId.Armor3, true) then
            armorLevels = 3
        elseif GetHasTech(self, kTechId.Armor2, true) then
            armorLevels = 2
        elseif GetHasTech(self, kTechId.Armor1, true) then
            armorLevels = 1
        end
    
    end
    
    return HeavyMarine.kBaseArmor + armorLevels * HeavyMarine.kArmorPerUpgradeLevel
end


function HeavyMarine:GetMaxSpeed(possible)
    local maxSpeed = HeavyMarine.kWalkMaxSpeed
    if possible then
        return maxSpeed * Marine.kRunMaxSpeed / Marine.kWalkMaxSpeed
    end
    if self:GetIsSprinting() then
        maxSpeed = maxSpeed * Marine.kRunMaxSpeed / Marine.kWalkMaxSpeed
    end
    local activeWeapon = self:GetActiveWeapon()
    local useModifier = 1
    if activeWeapon and self.isUsing and activeWeapon:GetMapName() == Builder.kMapName then
        useModifier = 0.5
    end
    return maxSpeed * self:GetSlowSpeedModifier() * useModifier
end

function HeavyMarine:GetMaxViewOffsetHeight()
    return Player.GetMaxViewOffsetHeight(self)*HeavyMarine.kScale
end

function HeavyMarine:GetCanJump()
    return false
end

function HeavyMarine:OnUpdateAnimationInput(modelMixin)
    Marine.OnUpdateAnimationInput(self, modelMixin)
    if self:GetIsSprinting() then
        modelMixin:SetAnimationInput("move", "run")
    end
    if not self:GetIsOnGround() and not self:GetIsOnLadder() then
        modelMixin:SetAnimationInput("move", "jump")
    end
end

function HeavyMarine:GetVariant()
    return 1
end

function HeavyMarine:GetVariantModel()
    return HeavyMarine.kModelName
end

function HeavyMarine:GetAnimationGraph()
    return HeavyMarine.kAnimationGraph
end

local baseOnInitialized = Marine.OnInitialized
function HeavyMarine:OnInitialized()
    baseOnInitialized(self)
    self:SetModel(HeavyMarine.kModelName, HeavyMarine.kAnimationGraph)
end

function HeavyMarine:OnAdjustModelCoords(coords)
    coords.xAxis = coords.xAxis * HeavyMarine.kScale
    coords.yAxis = coords.yAxis * HeavyMarine.kScale
    coords.zAxis = coords.zAxis * HeavyMarine.kScale
    return coords
end

Shared.LinkClassToMap("HeavyMarine", HeavyMarine.kMapName, networkVars, true)
