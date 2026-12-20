-- ======= Copyright (c) 2003-2026, Unknown Worlds Entertainment, Inc. All rights reserved. =======
--
-- lua/GUIExoWeaponBars.lua
--
-- One bar per exo arm beside the crosshair (minigun and flamer heat, railgun charge, claw
-- readiness), drawn whether or not the exo viewmodel is shown.
--
-- ========= For more information, visit us at http://www.unknownworlds.com =====================

class 'GUIExoWeaponBars' (GUIScript)

local kInnerOffset = 90
local kThickness = 7.5
local kHeight = 64
local kTextGap = 4

local kOuterEdgeAlpha = 179 / 255
local kInnerEdgeAlpha = 72 / 255

local kBaseColor = Color(0, 0.6117, 1, 1)
local kWarnColor = Color(1, 0.5, 0.2, 1)
local kHotColor = Color(1, 0.12, 0.08, 1)
local kOverheatPulseColor = Color(1, 0.75, 0.7, 1)
local kOverheatPulseRate = 10
local kChargeReadyColor = Color(1, 1, 1, 1)
local kClawReadyColor = Color(0.72, 0.72, 0.72, 1)
local kClawSwingColor = Color(1, 1, 1, 1)

local kClawSwingTime = Shared.GetAnimationLength("models/marine/exosuit/exosuit_cm_view.model", "attack_l")
if not kClawSwingTime or kClawSwingTime <= 0 then
    kClawSwingTime = 0.8667
end
local kHeatWarnFrom = 0.5
local kHeatWarnAt = 0.75

local scratchVector = Vector(0, 0, 0)

local function LerpColor(out, a, b, t)
    out.r = a.r + (b.r - a.r) * t
    out.g = a.g + (b.g - a.g) * t
    out.b = a.b + (b.b - a.b) * t
    out.a = a.a + (b.a - a.a) * t
end

local function CopyColor(out, c, alpha)
    out.r, out.g, out.b, out.a = c.r, c.g, c.b, alpha or c.a
end

local function GetSlotWeapon(id)
    if id and id ~= Entity.invalidId then
        return Shared.GetEntity(id)
    end
    return nil
end

local function CreateStrip(parent, x, width, height, alpha)
    local strip = GetGUIManager():CreateGraphicItem()
    strip:SetPosition(Vector(x, 0, 0))
    strip:SetSize(Vector(width, height, 0))
    strip:SetColor(Color(1, 1, 1, alpha))
    parent:AddChild(strip)
end

function GUIExoWeaponBars:CreateBar(side)

    local thick, height, edge = self.thick, self.height, self.edge
    local bar = { color = Color(1, 1, 1, 1), appliedColor = Color(0, 0, 0, 0), shown = false, labelLocked = false, textHot = false }

    bar.root = GetGUIManager():CreateGraphicItem()
    bar.root:SetLayer(kGUILayerPlayerHUD)
    bar.root:SetAnchor(GUIItem.Middle, GUIItem.Center)
    bar.root:SetColor(Color(0, 0, 0, 0))
    bar.root:SetSize(Vector(thick, height, 0))
    bar.root:SetPosition(Vector(side < 0 and -(self.inner + thick) or self.inner, -height / 2, 0))
    bar.root:SetIsVisible(false)

    CreateStrip(bar.root, 0, edge, height, kOuterEdgeAlpha)
    CreateStrip(bar.root, edge, edge, height, kInnerEdgeAlpha)
    CreateStrip(bar.root, thick - 2 * edge, edge, height, kInnerEdgeAlpha)
    CreateStrip(bar.root, thick - edge, edge, height, kOuterEdgeAlpha)

    bar.fill = GetGUIManager():CreateGraphicItem()
    bar.fill:SetSize(Vector(thick - 2 * edge, 0, 0))
    bar.fill:SetPosition(Vector(edge, height, 0))
    bar.root:AddChild(bar.fill)

    bar.text = GetGUIManager():CreateTextItem()
    bar.text:SetFontName(Fonts.kAgencyFB_Small)
    bar.text:SetScale(GetScaledVector() * self.crosshairScale)
    bar.text:SetAnchor(GUIItem.Middle, GUIItem.Bottom)
    bar.text:SetTextAlignmentX(GUIItem.Align_Center)
    bar.text:SetTextAlignmentY(GUIItem.Align_Min)
    bar.text:SetPosition(Vector(0, self.textGap, 0))
    bar.text:SetDropShadowEnabled(true)
    GUIMakeFontScale(bar.text)
    bar.root:AddChild(bar.text)

    return bar

end

function GUIExoWeaponBars:Initialize()

    if self.visible == nil then
        self.visible = true
    end

    local crosshairScale = GetAdvancedOption("crosshairscale")
    self.crosshairScale = crosshairScale > 1 and crosshairScale or 1

    local function Px(value)
        return math.max(1, math.floor(GUIScale(value) * self.crosshairScale + 0.5))
    end

    self.inner = Px(kInnerOffset)
    self.thick = math.max(4, Px(kThickness))
    self.height = Px(kHeight)
    self.edge = math.max(1, math.floor(self.thick / 10 + 0.5))
    self.textGap = Px(kTextGap)

    self.left = self:CreateBar(-1)
    self.right = self:CreateBar(1)

end

function GUIExoWeaponBars:Uninitialize()

    if self.left then
        GUI.DestroyItem(self.left.root)
        GUI.DestroyItem(self.right.root)
        self.left = nil
        self.right = nil
    end

end

function GUIExoWeaponBars:OnResolutionChanged()
    self:Uninitialize()
    self:Initialize()
end

function GUIExoWeaponBars:SetIsVisible(state)
    self.visible = state
end

function GUIExoWeaponBars:GetIsVisible()
    return self.visible
end

local function GetIsLocked(weapon)
    return weapon ~= nil and weapon:isa("Minigun") and weapon.overheated
end

function GetExoWeaponBarsHolder(player)

    if not player or not player:isa("Exo") or not player:GetIsAlive() then
        return nil
    end

    local holder = player:GetActiveWeapon()
    if not holder or not holder:isa("ExoWeaponHolder") then
        return nil
    end

    if GetAdvancedOption("exoweaponbars") then
        return holder, true, true
    end

    local leftLocked = GetIsLocked(GetSlotWeapon(holder.leftWeaponId))
    local rightLocked = GetIsLocked(GetSlotWeapon(holder.rightWeaponId))
    if leftLocked or rightLocked then
        return holder, leftLocked, rightLocked
    end

    return nil

end

local function SetShown(bar, shown)
    if bar.shown ~= shown then
        bar.shown = shown
        bar.root:SetIsVisible(shown)
    end
end

function GUIExoWeaponBars:UpdateBar(bar, weapon)

    local color = bar.color
    local fraction
    local overheated = false

    if not weapon then

        SetShown(bar, false)
        return

    elseif weapon:isa("Minigun") then

        fraction = Clamp(weapon.heatAmount, 0, 1)
        if weapon.overheated or fraction >= 1 then
            overheated = true
            LerpColor(color, kHotColor, kOverheatPulseColor, (math.sin(Shared.GetTime() * kOverheatPulseRate) + 1) / 2)
        elseif fraction < kHeatWarnFrom then
            CopyColor(color, kBaseColor)
        elseif fraction < kHeatWarnAt then
            LerpColor(color, kBaseColor, kWarnColor, (fraction - kHeatWarnFrom) / (kHeatWarnAt - kHeatWarnFrom))
        else
            LerpColor(color, kWarnColor, kHotColor, (fraction - kHeatWarnAt) / (1 - kHeatWarnAt))
        end

    elseif weapon:isa("Railgun") then

        fraction = Clamp(weapon:GetChargeAmount(), 0, 1)
        CopyColor(color, weapon:GetIsReadyToFire() and kChargeReadyColor or kBaseColor)

    elseif weapon:isa("Claw") then

        if weapon.clawAttacking then
            if not bar.clawStart then
                bar.clawStart = Shared.GetTime()
            end
            fraction = 1 - ((Shared.GetTime() - bar.clawStart) % kClawSwingTime) / kClawSwingTime
        else
            bar.clawStart = nil
            fraction = 1
        end
        CopyColor(color, weapon.clawAttacking and kClawSwingColor or kClawReadyColor)

    else
        SetShown(bar, false)
        return
    end

    if fraction ~= bar.fraction then

        bar.fraction = fraction
        local fillHeight = self.height * fraction
        scratchVector.x = self.thick - 2 * self.edge
        scratchVector.y = fillHeight
        bar.fill:SetSize(scratchVector)
        scratchVector.x = self.edge
        scratchVector.y = self.height - fillHeight
        bar.fill:SetPosition(scratchVector)

    end

    local locked = fraction > 0 and GetIsLocked(weapon)
    local label
    if locked then
        local remaining = fraction / Minigun.kCoolDownRate - (1 / Minigun.kCoolDownRate - Minigun.kOverheatDuration)
        label = math.ceil(math.max(remaining, 0) * 10)
    else
        label = math.floor(fraction * 100 + 0.5)
    end
    if label ~= bar.label or locked ~= bar.labelLocked then
        bar.label = label
        bar.labelLocked = locked
        bar.text:SetText(locked and string.format("%.1f s", label / 10) or string.format("%d%%", label))
    end

    local applied = bar.appliedColor
    if color.r ~= applied.r or color.g ~= applied.g or color.b ~= applied.b or color.a ~= applied.a then
        CopyColor(applied, color)
        bar.fill:SetColor(color)
        if not overheated then
            bar.text:SetColor(color)
        end
    end

    if overheated ~= bar.textHot then
        bar.textHot = overheated
        bar.text:SetColor(overheated and kHotColor or color)
    end

    SetShown(bar, true)

end

function GUIExoWeaponBars:Update(deltaTime)

    PROFILE("GUIExoWeaponBars:Update")

    local holder, showLeft, showRight
    if self.visible then
        holder, showLeft, showRight = GetExoWeaponBarsHolder(Client.GetLocalPlayer())
    end
    if holder then
        self:UpdateBar(self.left, showLeft and GetSlotWeapon(holder.leftWeaponId) or nil)
        self:UpdateBar(self.right, showRight and GetSlotWeapon(holder.rightWeaponId) or nil)
    else
        SetShown(self.left, false)
        SetShown(self.right, false)
    end

end
