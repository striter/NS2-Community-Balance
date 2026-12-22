
-- ======= Copyright (c) 2003-2011, Unknown Worlds Entertainment, Inc. All rights reserved. =======
--
-- lua\GUICommanderTooltip.lua
--
-- Created by: Brian Cronin (brianc@unknownworlds.com)
--
-- Manages displaying a tooltip for the commander when mousing over the UI.
--
-- ========= For more information, visit us at http://www.unknownworlds.com =====================

Script.Load("lua/GUIScript.lua")
Script.Load("lua/GUISelectionPanel.lua")

class 'GUICommanderTooltip' (GUIScript)

GUICommanderTooltip.kAlienBackgroundTexture = "ui/alien_commander_textures.dds"
GUICommanderTooltip.kMarineBackgroundTexture = "ui/marine_commander_textures.dds"

GUICommanderTooltip.kBackgroundTopCoords = { X1 = 0, Y1 = 411, X2 = 461, Y2 = 478 }
GUICommanderTooltip.kBackgroundTopHeight = GUICommanderTooltip.kBackgroundTopCoords.Y2 - GUICommanderTooltip.kBackgroundTopCoords.Y1
GUICommanderTooltip.kBackgroundCenterCoords = { X1 = 0, Y1 = 478, X2 = 461, Y2 = 578 }
GUICommanderTooltip.kBackgroundBottomCoords = { X1 = 0, Y1 = 578, X2 = 461, Y2 = 578 + 67 }
GUICommanderTooltip.kBackgroundBottomHeight = GUICommanderTooltip.kBackgroundBottomCoords.Y2 - GUICommanderTooltip.kBackgroundBottomCoords.Y1

GUICommanderTooltip.WorkerIconCoords = {280, 363, 320, 411}

GUICommanderTooltip.kResourceIconTextureCoordinates = { }
-- Team coordinates.
table.insert(GUICommanderTooltip.kResourceIconTextureCoordinates, { X1 = 192, Y1 = 363, X2 = 240, Y2 = 411}) -- team res
-- Personal coordinates.
table.insert(GUICommanderTooltip.kResourceIconTextureCoordinates, { X1 = 144, Y1 = 363, X2 = 192, Y2 = 411}) -- personal res
-- Energy coordinates.
table.insert(GUICommanderTooltip.kResourceIconTextureCoordinates, { X1 = 192, Y1 = 363, X2 = 240, Y2 = 411}) -- energy
-- Ammo coordinates.
table.insert(GUICommanderTooltip.kResourceIconTextureCoordinates, { X1 = 192, Y1 = 363, X2 = 240, Y2 = 411}) -- ammo (no texture and not used)

GUICommanderTooltip.kResourceColors = { Color(0, 1, 0, 1), Color(0.2, 0.4, 1, 1), Color(1, 0, 1, 1) }

GUICommanderTooltip.kStatIconTexture = "ui/commander_stat_icons.dds"
-- Health and armor sample a centered 48px window of their cell so the glyphs match the others in size.
GUICommanderTooltip.kStatIconCoords =
{
    research = { 0, 0, 64, 64 },
    cooldown = { 64, 0, 128, 64 },
    speed = { 128, 0, 192, 64 },
    health = { 200, 8, 248, 56 },
    armor = { 264, 8, 312, 56 },
}
GUICommanderTooltip.kStatIconColors = { [kMarineTeamType] = Color(0.7, 0.9, 1, 1), [kAlienTeamType] = Color(1, 0.79, 0.3, 1) }

local kStatFields = { "health", "armor", "speed", "research", "cooldown" }

local statValues = { }
local secondsFormat
local speedFormat

local function FormatWhole(value)
    return ToString(math.floor(value + 0.5))
end

local function FormatSpeed(speed)

    if math.abs(speed - math.floor(speed + 0.5)) < 0.05 then
        return FormatWhole(speed)
    end

    return string.format("%.1f", speed)

end

local function LookupStat(techId, key)
    local value = LookupTechData(techId, key, 0)
    return type(value) == "number" and value or 0
end

local function GetClassMoveSpeed(techId)

    local class = rawget(_G, EnumToString(kTechId, techId))
    if type(class) ~= "table" then
        return 0
    end

    local speed = rawget(class, "kMoveSpeed")
    if type(speed) ~= "number" then
        return 0
    end

    return speed * (rawget(class, "kMaxSpeedMultiplier") or 1)

end

local function BuildStatValues(techId)

    local health = LookupStat(techId, kTechDataMaxHealth)
    local armor = LookupStat(techId, kTechDataMaxArmor)
    local research = LookupStat(techId, kTechDataResearchTimeKey) * kResearchMod
    local cooldown = LookupStat(techId, kTechDataCooldown)
    local speed
    local showZeroSpeed = false

    if techId == kTechId.DrifterEgg then
        speed = Drifter.kMoveSpeed
    elseif techId == kTechId.ARCDeploy then
        health, armor, speed, showZeroSpeed = kARCDeployedHealth, kARCDeployedArmor, 0, true
    elseif techId == kTechId.ARCUndeploy then
        health, armor, speed = kARCHealth, kARCArmor, ARC.kMoveSpeed
    else
        speed = GetClassMoveSpeed(techId)
    end

    if health <= 0 and armor <= 0 and speed <= 0 and not showZeroSpeed and research <= 0 and cooldown <= 0 then
        return false
    end

    secondsFormat = secondsFormat or Locale.ResolveString("STAT_SECONDS_FORMAT")
    speedFormat = speedFormat or Locale.ResolveString("STAT_SPEED_FORMAT")

    return
    {
        health = health > 0 and FormatWhole(health) or nil,
        armor = (armor > 0 or health > 0) and FormatWhole(armor) or nil,
        speed = (speed > 0 or showZeroSpeed) and string.format(speedFormat, FormatSpeed(speed)) or nil,
        research = research > 0 and string.format(secondsFormat, FormatWhole(research)) or nil,
        cooldown = cooldown > 0 and string.format(secondsFormat, FormatWhole(cooldown)) or nil,
    }

end

-- BoneWall health scales with biomass at spawn instead of using TechData. Build 344 has no
-- GetBoneWallMaxHealth, so the curve is inlined from BoneWall:OnInitialized.
local function GetBoneWallHealth()

    local teamInfo = GetTeamInfoEntity(kTeam2Index)
    local level = teamInfo and teamInfo.GetBioMassLevel and teamInfo:GetBioMassLevel() or 0

    return kBoneWallHealth + math.max(0, level - 1) * kBoneWallHealthPerBioMass

end

local kBackgroundNoiseTexture = "ui/alien_commander_bg_smoke.dds"
local kSmokeyBackgroundSize

local function UpdateItemsGUIScale(self)
    GUICommanderTooltip.kBackgroundExtraXOffset = GUIScale(26)
    GUICommanderTooltip.kBackgroundExtraYOffset = GUIScale(28)
    GUICommanderTooltip.kTextFontSize = GUIScale(16)
    GUICommanderTooltip.kTextXOffset = GUIScale(30)
    GUICommanderTooltip.kTextYOffset = GUICommanderTooltip.kTextFontSize + GUIScale(10)

    GUICommanderTooltip.kHotkeyFontSize = GUIScale(16)
    GUICommanderTooltip.kHotkeyXOffset = GUIScale(5)

    GUICommanderTooltip.kResourceIconSize = GUIScale(32)
    GUICommanderTooltip.kResourceIconTextureWidth = GUIScale(32)
    GUICommanderTooltip.kResourceIconTextureHeight = GUIScale(32)
    GUICommanderTooltip.kResourceIconXOffset = -GUIScale(40)
    GUICommanderTooltip.kResourceIconYOffset = GUIScale(20)

    GUICommanderTooltip.kCostFontSize = GUIScale(16)
    GUICommanderTooltip.kCostXOffset = -GUIScale(2)

    GUICommanderTooltip.kRequiresFontSize = GUIScale(16)
    GUICommanderTooltip.kRequiresTextMaxHeight = GUIScale(32)
    GUICommanderTooltip.kRequiresYOffset = GUIScale(10)

    GUICommanderTooltip.kEnablesFontSize = GUIScale(16)
    GUICommanderTooltip.kEnablesTextMaxHeight = GUIScale(64)
    GUICommanderTooltip.kEnablesYOffset = GUIScale(10)

    GUICommanderTooltip.kInfoFontSize = GUIScale(16)
    GUICommanderTooltip.kInfoTextMaxHeight = GUIScale(48)
    GUICommanderTooltip.kInfoYOffset = GUIScale(10)

    GUICommanderTooltip.kStatRowYOffset = GUIScale(8)
    GUICommanderTooltip.kStatIconTextGap = GUIScale(4)
    GUICommanderTooltip.kStatEntryGap = GUIScale(20)
    GUICommanderTooltip.kStatEntryMinGap = GUIScale(8)
    -- Bold figures render wider than GetTextWidth reports; only applied when a row has to be squeezed.
    GUICommanderTooltip.kStatTextSlack = GUIScale(3)
    
    kSmokeyBackgroundSize = GUIScale(Vector(400, 640, 0))
end

function GUICommanderTooltip:OnResolutionChanged(oldX, oldY, newX, newY)
    self:Uninitialize()
    self:Initialize()
    
    local minimapScript = ClientUI.GetScript("GUIMinimapFrame")
    if minimapScript.buttonsScript then
        self:Register(minimapScript.buttonsScript)
    end
end

function GUICommanderTooltip:Initialize()

    self.cachedHudDetail = Client.GetHudDetail()

    UpdateItemsGUIScale(self)
    
    self.textureName = GUICommanderTooltip.kMarineBackgroundTexture
    if CommanderUI_IsAlienCommander() then
        self.textureName = GUICommanderTooltip.kAlienBackgroundTexture
    end
    
    self.tooltipWidth = 466 * GUIScale(kCommanderGUIsGlobalScale)
    self.tooltipHeight = GUIScale(40)
    
    self.tooltipY = -GUIScale(60)
    self.titleDrop = 0
    
    self.registeredScripts = {}
    
    self:InitializeBackground()
    
    local fontName = Fonts.kAgencyFB_Small
    
    self.text = GUIManager:CreateTextItem()
    self.text:SetFontSize(GUICommanderTooltip.kTextFontSize)
    self.text:SetScale(GetScaledVector())
    self.text:SetAnchor(GUIItem.Left, GUIItem.Top)
    self.text:SetTextAlignmentX(GUIItem.Align_Min)
    self.text:SetTextAlignmentY(GUIItem.Align_Min)
    self.text:SetPosition(Vector(GUICommanderTooltip.kTextXOffset, GUICommanderTooltip.kTextYOffset, 0))
    self.text:SetColor(Color(1, 1, 1, 1))
    self.text:SetFontIsBold(true)
    self.text:SetFontName(fontName)
    GUIMakeFontScale(self.text)
    self.background:AddChild(self.text)
    
    self.hotkey = GUIManager:CreateTextItem()
    self.hotkey:SetFontSize(GUICommanderTooltip.kHotkeyFontSize)
    self.hotkey:SetScale(GetScaledVector())
    self.hotkey:SetAnchor(GUIItem.Right, GUIItem.Top)
    self.hotkey:SetTextAlignmentX(GUIItem.Align_Min)
    self.hotkey:SetTextAlignmentY(GUIItem.Align_Min)
    self.hotkey:SetPosition(Vector(GUICommanderTooltip.kHotkeyXOffset, 0, 0))
    self.hotkey:SetColor(Color(1, 1, 1, 1))
    self.hotkey:SetFontIsBold(true)
    self.hotkey:SetFontName(fontName)
    GUIMakeFontScale(self.hotkey)
    self.text:AddChild(self.hotkey)
    
    self.resourceIcon = GUIManager:CreateGraphicItem()
    self.resourceIcon:SetSize(Vector(GUICommanderTooltip.kResourceIconSize, GUICommanderTooltip.kResourceIconSize, 0))
    self.resourceIcon:SetAnchor(GUIItem.Right, GUIItem.Top)
    self.resourceIcon:SetPosition(Vector(-GUICommanderTooltip.kResourceIconSize + GUICommanderTooltip.kResourceIconXOffset, GUICommanderTooltip.kResourceIconYOffset, 0))
    self.resourceIcon:SetTexture(self.textureName)
    self.resourceIcon:SetIsVisible(false)
    self.background:AddChild(self.resourceIcon)
    
    self.cost = GUIManager:CreateTextItem()
    self.cost:SetFontSize(GUICommanderTooltip.kCostFontSize)
    self.cost:SetScale(GetScaledVector())
    self.cost:SetAnchor(GUIItem.Left, GUIItem.Top)
    self.cost:SetTextAlignmentX(GUIItem.Align_Max)
    self.cost:SetTextAlignmentY(GUIItem.Align_Center)
    self.cost:SetPosition(Vector(GUICommanderTooltip.kCostXOffset, GUICommanderTooltip.kResourceIconSize / 2, 0))
    self.cost:SetColor(Color(1, 1, 1, 1))
    self.cost:SetFontIsBold(true)
    self.cost:SetFontName(fontName)
    GUIMakeFontScale(self.cost)
    self.resourceIcon:AddChild(self.cost)
    
    self.supplyIcon = GUIManager:CreateGraphicItem()
    self.supplyIcon:SetSize(Vector(GUICommanderTooltip.kResourceIconSize, GUICommanderTooltip.kResourceIconSize, 0))
    self.supplyIcon:SetAnchor(GUIItem.Right, GUIItem.Top)
    self.supplyIcon:SetPosition(Vector(-GUICommanderTooltip.kResourceIconSize * 3 + GUICommanderTooltip.kResourceIconXOffset, GUICommanderTooltip.kResourceIconYOffset, 0))
    self.supplyIcon:SetTexture(self.textureName)
    self.supplyIcon:SetTexturePixelCoordinates(GUIUnpackCoords(GUICommanderTooltip.WorkerIconCoords))
    self.supplyIcon:SetIsVisible(false)
    self.background:AddChild(self.supplyIcon)
    
    self.supplyText = GUIManager:CreateTextItem()
    self.supplyText:SetFontSize(GUICommanderTooltip.kCostFontSize)
    self.supplyText:SetScale(GetScaledVector())
    self.supplyText:SetAnchor(GUIItem.Left, GUIItem.Top)
    self.supplyText:SetTextAlignmentX(GUIItem.Align_Max)
    self.supplyText:SetTextAlignmentY(GUIItem.Align_Center)
    self.supplyText:SetPosition(Vector(GUICommanderTooltip.kCostXOffset, GUICommanderTooltip.kResourceIconSize / 2, 0))
    self.supplyText:SetColor(Color(1, 1, 1, 1))
    self.supplyText:SetFontIsBold(true)
    self.supplyText:SetFontName(fontName)
    GUIMakeFontScale(self.supplyText)
    self.supplyIcon:AddChild(self.supplyText)
    
    self.biomassIcon = GUIManager:CreateGraphicItem()
    self.biomassIcon:SetSize(Vector(GUICommanderTooltip.kResourceIconSize, GUICommanderTooltip.kResourceIconSize, 0))
    self.biomassIcon:SetAnchor(GUIItem.Right, GUIItem.Top)
    self.biomassIcon:SetPosition(Vector(-GUICommanderTooltip.kResourceIconSize * 5 + GUICommanderTooltip.kResourceIconXOffset, GUICommanderTooltip.kResourceIconYOffset, 0))
    self.biomassIcon:SetTexture("ui/buildmenu.dds")
    self.biomassIcon:SetTexturePixelCoordinates(GUIUnpackCoords(GetTextureCoordinatesForIcon(kTechId.Biomass)))
    self.biomassIcon:SetIsVisible(false)
    self.background:AddChild(self.biomassIcon)
    
    self.biomassText = GUIManager:CreateTextItem()
    self.biomassText:SetFontSize(GUICommanderTooltip.kCostFontSize)
    self.biomassText:SetScale(GetScaledVector())
    self.biomassText:SetAnchor(GUIItem.Left, GUIItem.Top)
    self.biomassText:SetTextAlignmentX(GUIItem.Align_Max)
    self.biomassText:SetTextAlignmentY(GUIItem.Align_Center)
    self.biomassText:SetPosition(Vector(GUICommanderTooltip.kCostXOffset, GUICommanderTooltip.kResourceIconSize / 2, 0))
    self.biomassText:SetColor(Color(1, 1, 1, 1))
    self.biomassText:SetFontIsBold(true)
    self.biomassText:SetFontName(fontName)
    GUIMakeFontScale(self.biomassText)
    self.biomassIcon:AddChild(self.biomassText)
    
    self.requires = GUIManager:CreateTextItem()
    self.requires:SetFontSize(GUICommanderTooltip.kRequiresFontSize)
    self.requires:SetScale(GetScaledVector())
    self.requires:SetAnchor(GUIItem.Left, GUIItem.Top)
    self.requires:SetTextAlignmentX(GUIItem.Align_Min)
    self.requires:SetTextAlignmentY(GUIItem.Align_Min)
    self.requires:SetColor(Color(1, 0, 0, 1))
    self.requires:SetText(Locale.ResolveString("COMM_REQUIRES"))
    self.requires:SetFontIsBold(true)
    self.requires:SetIsVisible(false)
    self.requires:SetFontName(fontName)
    GUIMakeFontScale(self.requires)
    self.background:AddChild(self.requires)
    
    self.requiresInfo = GUIManager:CreateTextItem()
    self.requiresInfo:SetFontSize(GUICommanderTooltip.kRequiresFontSize)
    self.requiresInfo:SetScale(GetScaledVector())
    self.requiresInfo:SetAnchor(GUIItem.Left, GUIItem.Bottom)
    self.requiresInfo:SetTextAlignmentX(GUIItem.Align_Min)
    self.requiresInfo:SetTextAlignmentY(GUIItem.Align_Min)
    self.requiresInfo:SetPosition(Vector(0, 0, 0))
    self.requiresInfo:SetColor(Color(1, 1, 1, 1))
    self.requiresInfo:SetFontIsBold(true)
    self.requiresInfo:SetFontName(fontName)
    GUIMakeFontScale(self.requiresInfo)
    local xClippedSize = (self.tooltipWidth - GUIScale(65)) / self.requiresInfo:GetScale().x
    local yClippedScale = self.requiresInfo:GetScale().y
    self.requiresInfo:SetTextClipped(true, xClippedSize, -1)
    self.requires:AddChild(self.requiresInfo)
    
    self.enables = GUIManager:CreateTextItem()
    self.enables:SetFontSize(GUICommanderTooltip.kEnablesFontSize)
    self.enables:SetScale(GetScaledVector())
    self.enables:SetAnchor(GUIItem.Left, GUIItem.Top)
    self.enables:SetTextAlignmentX(GUIItem.Align_Min)
    self.enables:SetTextAlignmentY(GUIItem.Align_Min)
    self.enables:SetColor(Color(0, 1, 0, 1))
    self.enables:SetText(Locale.ResolveString("COMM_ENABLES"))
    self.enables:SetFontIsBold(true)
    self.enables:SetIsVisible(false)
    self.enables:SetFontName(fontName)
    GUIMakeFontScale(self.enables)
    self.background:AddChild(self.enables)
    
    self.enablesInfo = GUIManager:CreateTextItem()
    self.enablesInfo:SetFontSize(GUICommanderTooltip.kEnablesFontSize)
    self.enablesInfo:SetScale(GetScaledVector())
    self.enablesInfo:SetAnchor(GUIItem.Left, GUIItem.Bottom)
    self.enablesInfo:SetTextAlignmentX(GUIItem.Align_Min)
    self.enablesInfo:SetTextAlignmentY(GUIItem.Align_Min)
    self.enablesInfo:SetPosition(Vector(0, 0, 0))
    self.enablesInfo:SetColor(Color(1, 1, 1, 1))
    self.enablesInfo:SetFontIsBold(true)
    self.enablesInfo:SetTextClipped(true, xClippedSize, -1)
    self.enablesInfo:SetFontName(fontName)
    GUIMakeFontScale(self.enablesInfo)
    self.enables:AddChild(self.enablesInfo)
    
    self.info = GUIManager:CreateTextItem()
    self.info:SetFontSize(GUICommanderTooltip.kInfoFontSize)
    self.info:SetScale(GetScaledVector())
    self.info:SetAnchor(GUIItem.Left, GUIItem.Top)
    self.info:SetTextAlignmentX(GUIItem.Align_Min)
    self.info:SetTextAlignmentY(GUIItem.Align_Min)
    self.info:SetColor(Color(1, 1, 1, 1))
    self.info:SetFontIsBold(true)
    self.info:SetTextClipped(true, xClippedSize, -1)
    self.info:SetIsVisible(false)
    self.info:SetFontName(fontName)
    GUIMakeFontScale(self.info)
    self.background:AddChild(self.info)

    self:InitializeStatRow(fontName)

end

function GUICommanderTooltip:InitializeStatRow(fontName)

    local teamType = CommanderUI_IsAlienCommander() and kAlienTeamType or kMarineTeamType
    local iconColor = GUICommanderTooltip.kStatIconColors[teamType]
    local iconSize = GUICommanderTooltip.kResourceIconSize

    self.statEntries = { }
    self.statTechId = nil
    self.statLiveHealth = nil
    self.statRowHeight = 0

    for i = 1, #kStatFields do

        local field = kStatFields[i]

        local icon = GUIManager:CreateGraphicItem()
        icon:SetAnchor(GUIItem.Left, GUIItem.Top)
        icon:SetSize(Vector(iconSize, iconSize, 0))
        icon:SetIsVisible(false)
        self.background:AddChild(icon)

        local text = GUIManager:CreateTextItem()
        text:SetFontSize(GUICommanderTooltip.kCostFontSize)
        text:SetScale(GetScaledVector())
        text:SetAnchor(GUIItem.Right, GUIItem.Top)
        text:SetTextAlignmentX(GUIItem.Align_Min)
        text:SetTextAlignmentY(GUIItem.Align_Center)
        text:SetColor(Color(1, 1, 1, 1))
        text:SetFontIsBold(true)
        text:SetFontName(fontName)
        GUIMakeFontScale(text)
        icon:AddChild(text)

        icon:SetTexture(GUICommanderTooltip.kStatIconTexture)
        icon:SetTexturePixelCoordinates(GUIUnpackCoords(GUICommanderTooltip.kStatIconCoords[field]))

        if field == "health" then
            icon:SetColor(GUISelectionPanel.kHealthBarColors[teamType])
            text:SetColor(GUISelectionPanel.kHealthBarColors[teamType])
        elseif field == "armor" then
            icon:SetColor(GUISelectionPanel.kArmorBarColors[teamType])
            text:SetColor(GUISelectionPanel.kArmorBarColors[teamType])
        else
            icon:SetColor(iconColor)
        end

        self.statEntries[i] = { field = field, icon = icon, text = text }

    end

end

function GUICommanderTooltip:LayoutStatRow(techId, text, liveHealth)

    local values = techId and statValues[techId]
    if values == nil and techId then
        values = BuildStatValues(techId)
        statValues[techId] = values
    end

    local iconSize = GUICommanderTooltip.kResourceIconSize
    local iconTextGap = GUICommanderTooltip.kStatIconTextGap
    local entriesWidth = 0
    local numShown = 0

    for i = 1, #self.statEntries do

        local entry = self.statEntries[i]
        local value = values and values[entry.field] or nil
        if value and liveHealth and entry.field == "health" then
            value = FormatWhole(liveHealth)
        end

        entry.shown = value ~= nil
        entry.icon:SetIsVisible(entry.shown)

        if value then
            entry.text:SetText(value)
            entry.width = iconSize + iconTextGap + entry.text:GetTextWidth(value) * entry.text:GetScale().x
            entriesWidth = entriesWidth + entry.width
            numShown = numShown + 1
        end

    end

    if numShown == 0 then
        self.statRowHeight = 0
        return
    end

    -- Gaps close up first, down to kStatEntryMinGap; only a row that still overflows then pulls the
    -- numbers toward their icons. The row ends at the right edge of the team res icon.
    local gap = GUICommanderTooltip.kStatEntryGap
    local slack = 0
    local textShift = 0
    local rowWidth = self.tooltipWidth + GUICommanderTooltip.kResourceIconXOffset - GUICommanderTooltip.kTextXOffset

    if numShown > 1 and entriesWidth + gap * (numShown - 1) > rowWidth then

        slack = GUICommanderTooltip.kStatTextSlack
        entriesWidth = entriesWidth + slack * numShown
        gap = Clamp((rowWidth - entriesWidth) / (numShown - 1), GUICommanderTooltip.kStatEntryMinGap, GUICommanderTooltip.kStatEntryGap)
        local overflow = entriesWidth + gap * (numShown - 1) - rowWidth
        if overflow > 0 then
            textShift = math.min(overflow / numShown, iconTextGap)
        end

    end

    local x = GUICommanderTooltip.kTextXOffset
    local y = self.text:GetPosition().y + self.text:GetTextHeight(text) * self.text:GetScale().y + GUICommanderTooltip.kStatRowYOffset

    for i = 1, #self.statEntries do

        local entry = self.statEntries[i]
        if entry.shown then
            entry.text:SetPosition(Vector(iconTextGap - textShift, iconSize / 2, 0))
            entry.icon:SetPosition(Vector(x, y, 0))
            x = x + entry.width + slack - textShift + gap
        end

    end

    self.statRowHeight = iconSize + GUICommanderTooltip.kStatRowYOffset

end

function GUICommanderTooltip:InitializeBackground()

    local minimal = self.cachedHudDetail == kHUDMode.Minimal

    self.backgroundTop = GUIManager:CreateGraphicItem()
    self.backgroundTop:SetAnchor(GUIItem.Right, GUIItem.Bottom)
    self.backgroundTop:SetSize(Vector(self.tooltipWidth, self.tooltipHeight, 0))
    self.backgroundTop:SetTexture(ConditionalValue(minimal, "ui/transparent.dds", self.textureName))
    GUISetTextureCoordinatesTable(self.backgroundTop, GUICommanderTooltip.kBackgroundTopCoords)
    
    self.background = self.backgroundTop
    self.background:SetLayer(kGUILayerCommanderHUD)
    
    self.backgroundCenter = GUIManager:CreateGraphicItem()
    self.backgroundCenter:SetAnchor(GUIItem.Left, GUIItem.Bottom)
    self.backgroundCenter:SetSize(Vector(self.tooltipWidth, self.tooltipHeight, 0))
    self.backgroundCenter:SetTexture(ConditionalValue(minimal, "ui/transparent.dds", self.textureName))
    GUISetTextureCoordinatesTable(self.backgroundCenter, GUICommanderTooltip.kBackgroundCenterCoords)
    self.backgroundTop:AddChild(self.backgroundCenter)
    
    self.backgroundBottom = GUIManager:CreateGraphicItem()
    self.backgroundBottom:SetAnchor(GUIItem.Left, GUIItem.Bottom)
    self.backgroundBottom:SetSize(Vector(self.tooltipWidth, GUICommanderTooltip.kBackgroundBottomHeight, 0))
    self.backgroundBottom:SetTexture(ConditionalValue(minimal, "ui/transparent.dds", self.textureName))
    GUISetTextureCoordinatesTable(self.backgroundBottom, GUICommanderTooltip.kBackgroundBottomCoords)
    self.backgroundCenter:AddChild(self.backgroundBottom)
    
    if PlayerUI_GetTeamType() == kAlienTeamType then
        self:InitSmokeyBackground()
    end

end

function GUICommanderTooltip:InitSmokeyBackground()

    self.smokeyBackground = GUIManager:CreateGraphicItem()
    self.smokeyBackground:SetAnchor(GUIItem.Middle, GUIItem.Center)
    self.smokeyBackground:SetSize(kSmokeyBackgroundSize)
    self.smokeyBackground:SetPosition(Vector(-kSmokeyBackgroundSize.x * 0.5, -kSmokeyBackgroundSize.y * 0.3, 0))
    self.smokeyBackground:SetShader("shaders/GUISmoke.surface_shader")
    self.smokeyBackground:SetTexture(ConditionalValue(self.cachedHudDetail == kHUDMode.Minimal, "ui/transparent.dds", "ui/alien_logout_smkmask.dds"))
    self.smokeyBackground:SetAdditionalTexture("noise", kBackgroundNoiseTexture)
    self.smokeyBackground:SetFloatParameter("correctionX", 0.5)
    self.smokeyBackground:SetFloatParameter("correctionY", 0.8)
    
    self.background:AddChild(self.smokeyBackground)

end

function GUICommanderTooltip:Uninitialize()

    -- inform registered scripts
    for i = 1, #self.registeredScripts do
        local script = self.registeredScripts[i]

        if script.OnTooltipDestroy then
            script:OnTooltipDestroy()
        end
    end

    -- Everything is attached to the background so uninitializing it will destroy all items.
    if self.background then
        GUI.DestroyItem(self.background)
    end
    
end

local function GetLeftEdge(self, icon, label, labelText)
    return self.tooltipWidth + icon:GetPosition().x - label:GetTextWidth(labelText) * label:GetScale().x
end

-- The title shares its row with the hotkey and the cost, supply and biomass icons. A title that
-- does not fit beside them moves to its own row below the icons.
function GUICommanderTooltip:LayoutTitle(text, hotkey, costNumber, supplyRequired, biomass)

    local rowEnd = math.huge
    if biomass > 0 then
        rowEnd = GetLeftEdge(self, self.biomassIcon, self.biomassText, "+ " .. ToString(biomass))
    elseif supplyRequired > 0 then
        rowEnd = GetLeftEdge(self, self.supplyIcon, self.supplyText, ToString(supplyRequired))
    elseif costNumber > 0 then
        rowEnd = GetLeftEdge(self, self.resourceIcon, self.cost, ToString(costNumber))
    end

    local titleEnd = GUICommanderTooltip.kTextXOffset + self.text:GetTextWidth(text) * self.text:GetScale().x + GUIScale(16)
    if string.len(hotkey) > 0 then
        titleEnd = titleEnd + self.hotkey:GetTextWidth("( " .. hotkey .. " )") * self.hotkey:GetScale().x
    end

    local drop = titleEnd > rowEnd and GUICommanderTooltip.kResourceIconSize or 0
    if drop ~= self.titleDrop then
        self.titleDrop = drop
        self.text:SetPosition(Vector(GUICommanderTooltip.kTextXOffset, GUICommanderTooltip.kTextYOffset + drop, 0))
        self.statTechId = nil
    end

end

function GUICommanderTooltip:UpdateData(text, hotkey, costNumber, requires, enables, info, typeNumber, supplyRequired, biomass, techId)

    self:LayoutTitle(text, hotkey, typeNumber ~= 0 and costNumber or 0, supplyRequired, biomass)

    local liveHealth = techId == kTechId.BoneWall and GetBoneWallHealth() or nil
    if techId ~= self.statTechId or liveHealth ~= self.statLiveHealth then
        self.statTechId = techId
        self.statLiveHealth = liveHealth
        self:LayoutStatRow(techId, text, liveHealth)
    end

    local totalTextHeight = self:CalculateTotalTextHeight(text, requires, enables, info) + self.statRowHeight + self.titleDrop
    self:UpdateSizeAndPosition(totalTextHeight)
    
    self.text:SetText(text)
    self.hotkey:SetText("( " .. hotkey .. " )")
    self.hotkey:SetIsVisible(string.len(hotkey) > 0)
    -- typeNumber may be 0 if the tech data hasn't been fully synced to the Client yet.
    if costNumber > 0 and typeNumber ~= 0 then
    
        self.resourceIcon:SetIsVisible(true)
        GUISetTextureCoordinatesTable(self.resourceIcon, GUICommanderTooltip.kResourceIconTextureCoordinates[typeNumber])
        self.cost:SetText(ToString(costNumber))
        
    else
        self.resourceIcon:SetIsVisible(false)
    end
    
    local nextYPosition = self.text:GetPosition().y + self.text:GetTextHeight(text) * self.text:GetScale().y + self.statRowHeight
    if string.len(requires) > 0 then
        self.requires:SetIsVisible(true)
        nextYPosition = nextYPosition + GUICommanderTooltip.kRequiresYOffset
        self.requires:SetPosition(Vector(GUICommanderTooltip.kTextXOffset, nextYPosition, 0))
        self.requiresInfo:SetText(requires)
    else
        self.requires:SetIsVisible(false)
    end
    
    if self.requires:GetIsVisible() then
        nextYPosition = self.requires:GetPosition().y + self.requires:GetTextHeight(self.requires:GetText()) * self.requires:GetScale().y + self.requiresInfo:GetTextHeight(self.requiresInfo:GetText()) * self.requires:GetScale().y
    end
    
    if string.len(enables) > 0 then
        nextYPosition = nextYPosition + GUICommanderTooltip.kEnablesYOffset
        self.enables:SetIsVisible(true)
        self.enables:SetPosition(Vector(GUICommanderTooltip.kTextXOffset, nextYPosition, 0))
        self.enablesInfo:SetText(enables)
    else
        self.enables:SetIsVisible(false)
    end
    
    if self.enables:GetIsVisible() then
    
        local enablesText = self.enablesInfo:GetText()
        if string.len(enablesText) > 0 then
            nextYPosition = self.enables:GetPosition().y + self.enables:GetTextHeight(self.enables:GetText()) * self.enables:GetScale().y + self.enablesInfo:GetTextHeight(self.enablesInfo:GetText()) * self.enablesInfo:GetScale().y
        end
        
    end

    if string.len(info) > 0 then
        nextYPosition = nextYPosition + GUICommanderTooltip.kInfoYOffset
        self.info:SetIsVisible(true)
        self.info:SetPosition(Vector(GUICommanderTooltip.kTextXOffset, nextYPosition, 0))
        self.info:SetText(info)
    else
        self.info:SetIsVisible(false)
    end
    
    if supplyRequired > 0 then
        self.supplyText:SetText(ToString(supplyRequired))
        self.supplyIcon:SetIsVisible(true)
    else
        self.supplyIcon:SetIsVisible(false)
    end
    
    if biomass > 0 then
        self.biomassText:SetText("+ " .. ToString(biomass))
        self.biomassIcon:SetIsVisible(true)
    else
        self.biomassIcon:SetIsVisible(false)
    end
    
end

-- Determine the height of the tooltip based on all the text inside of it.
function GUICommanderTooltip:CalculateTotalTextHeight(text, requires, enables, info)

    local totalHeight = 0
    
    if string.len(text) > 0 then
        totalHeight = totalHeight + self.text:GetTextHeight(text) * self.text:GetScale().y
    end
    
    if string.len(requires) > 0 then
        totalHeight = totalHeight + self.requiresInfo:GetTextHeight(requires) * self.requiresInfo:GetScale().y + GUICommanderTooltip.kRequiresYOffset
    end
    
    if string.len(enables) > 0 then
        totalHeight = totalHeight + self.enablesInfo:GetTextHeight(enables) * self.enablesInfo:GetScale().y + GUICommanderTooltip.kEnablesYOffset
    end
    
    if string.len(info) > 0 then
        totalHeight = totalHeight + self.info:GetTextHeight(info) * self.info:GetScale().y + GUICommanderTooltip.kInfoYOffset
    end
    
    return totalHeight

end

function GUICommanderTooltip:UpdateSizeAndPosition(totalTextHeight)
    
    local topAndBottomHeight = GUICommanderTooltip.kBackgroundTopHeight - GUICommanderTooltip.kBackgroundBottomHeight
    local adjustedHeight = self.tooltipHeight + totalTextHeight - topAndBottomHeight
    self.backgroundCenter:SetSize(Vector(self.tooltipWidth, adjustedHeight, 0))
    
    local adjustedY = self.tooltipY - self.tooltipHeight - totalTextHeight - topAndBottomHeight - GUICommanderTooltip.kBackgroundExtraYOffset - GUIScale(280)
    self.background:SetPosition(Vector(-GUIScale(310) - GUICommanderTooltip.kBackgroundExtraXOffset, adjustedY, 0))

end

function GUICommanderTooltip:SetIsVisible(setIsVisible)

    self.background:SetIsVisible(setIsVisible)

end

function GUICommanderTooltip:GetBackground()
    return self.background
end

function GUICommanderTooltip:Register(script)
    table.insertunique(self.registeredScripts, script)
end

function GUICommanderTooltip:Update(deltaTime)
        
    PROFILE("GUICommanderTooltip:Update")

    local newHudDetail = Client.GetHudDetail()
    if self.cachedHudDetail ~= newHudDetail then

        self.cachedHudDetail = newHudDetail
        local minimal = self.cachedHudDetail == kHUDMode.Minimal

        self.backgroundTop:SetTexture(ConditionalValue(minimal, "ui/transparent.dds", self.textureName))
        self.backgroundCenter:SetTexture(ConditionalValue(minimal, "ui/transparent.dds", self.textureName))
        self.backgroundBottom:SetTexture(ConditionalValue(minimal, "ui/transparent.dds", self.textureName))

        if self.smokeyBackground then
            self.smokeyBackground:SetTexture(ConditionalValue(self.cachedHudDetail == kHUDMode.Minimal, "ui/transparent.dds", "ui/alien_logout_smkmask.dds"))
        end
    end
    
    local tooltipData

    for _, script in ipairs(self.registeredScripts) do
    
        if not tooltipData then
            tooltipData = script:GetTooltipData()
        end
    
    end

    if tooltipData then
    
        self:UpdateData(tooltipData.text, tooltipData.hotKey, tooltipData.costNumber, tooltipData.requires, tooltipData.enabled, tooltipData.info, tooltipData.resourceType, tooltipData.supply, tooltipData.biomass, tooltipData.techId)
        self.background:SetIsVisible(true)
    
    else
        self.background:SetIsVisible(false)
    end

end

