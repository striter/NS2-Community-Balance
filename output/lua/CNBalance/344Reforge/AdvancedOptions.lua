local kGameCategory = "ADVANCED_CATEGORY_GAME"
local kCommanderCategory = "ADVANCED_CATEGORY_COMMANDER"
local kGeneralCategory = "ADVANCED_CATEGORY_GENERAL"

local function AddGameplayCheckbox(category, key, labelKey, tooltipKey, optionPath, default, parent)

	AdvancedOptions[key] =
	{
		label = Locale.ResolveString(labelKey),
		tooltip = Locale.ResolveString(tooltipKey),
		category = category,

		guiType = "checkbox",
		optionPath = optionPath,
		optionType = "bool",
		default = default,
		parent = parent,
	}

end

local function AddGameplaySlider(category, key, labelKey, tooltipKey, optionPath, default, parent)

	AdvancedOptions[key] =
	{
		label = Locale.ResolveString(labelKey) .. ": ",
		tooltip = Locale.ResolveString(tooltipKey),
		category = category,

		guiType = "slider",
		optionPath = optionPath,
		optionType = "float",
		default = default,
		minValue = 0,
		maxValue = 1,
		decimalPlaces = 2,
		parent = parent,
	}

end

local function MoveAdvancedOptionToCategory(category, key)

	local option = AdvancedOptions[key]
	if option then
		option.category = category
	end

end

-- The 345 blip color pickers can only name the five vanilla weapons, ns2.0 adds more than that.
AdvancedOptions["weaponblipscustom"] = nil
AdvancedOptions["weaponcolor_rifle"] = nil
AdvancedOptions["weaponcolor_shotgun"] = nil
AdvancedOptions["weaponcolor_flamethrower"] = nil
AdvancedOptions["weaponcolor_gl"] = nil
AdvancedOptions["weaponcolor_hmg"] = nil

AdvancedOptions["hiveresearchdisplay"] = nil
AdvancedOptions["teamcooldowns"] = nil

AddGameplayCheckbox("HUD", "weaponDisplay", "WEAPON_DISPLAY", "OPTION_WEAPON_DISPLAY", "wd_enabled", true)
AddGameplayCheckbox(kCommanderCategory, "commWeaponDisplay", "COMM_WEAPON_DISPLAY", "OPTION_COMM_WEAPON_DISPLAY", "wd_comm_enabled", true)
AddGameplayCheckbox(kCommanderCategory, "alienStructurePlacement", "ALIEN_STRUCTURE_PLACEMENT", "OPTION_ALIEN_STRUCTURE_PLACEMENT", "isp_alien_enabled", true)
AddGameplayCheckbox(kCommanderCategory, "marineStructurePlacement", "MARINE_STRUCTURE_PLACEMENT", "OPTION_MARINE_STRUCTURE_PLACEMENT", "isp_marine_enabled_2", true)
AddGameplayCheckbox(kCommanderCategory, "improvedRotationPlacement", "IMPROVED_ROTATION_PLACEMENT", "OPTION_IMPROVED_ROTATION_PLACEMENT", "isp_orientation_enabled", true)

-- The minimap fog options keep their vanilla option paths, so MapBlip/GUIMinimap still pick them up
-- at load; this only re-pushes the change so the map updates without a restart.
local function SyncFogOptions()

	if GUIMinimap then
		GUIMinimap.kFogBlipsEnabled = GetAdvancedOption("fogOfWar")
	end

	if MapBlip then
		MapBlip.kFogFadeoutEnabled = GetAdvancedOption("fogOfWarFadeout")
		MapBlip.kFogTransparency = GetAdvancedOption("fogOfWarOpacity")
		MapBlip.kFogGrayness = GetAdvancedOption("fogOfWarGrayness")
	end

end

AddGameplayCheckbox("MAP", "fogOfWar", "OPTION_FOG_OF_WAR", "OPTION_FOG_OF_WAR_TOOLTIP", "fogofwar_enabled", true)
AdvancedOptions["fogOfWar"].hideValues = { false }
AddGameplayCheckbox("MAP", "fogOfWarFadeout", "OPTION_FOG_OF_WAR_FADEOUT", "OPTION_FOG_OF_WAR_FADEOUT_TOOLTIP", "fogofwar_fadeout_enabled", true, "fogOfWar")
AddGameplaySlider("MAP", "fogOfWarOpacity", "OPTION_FOG_OF_WAR_OPACITY", "OPTION_FOG_OF_WAR_OPACITY_TOOLTIP", "fogofwar_opacity", 0.8, "fogOfWar")
AddGameplaySlider("MAP", "fogOfWarGrayness", "OPTION_FOG_OF_WAR_GRAYNESS", "OPTION_FOG_OF_WAR_GRAYNESS_TOOLTIP", "fogofwar_grayness", 0.75, "fogOfWar")

AdvancedOptions["fogOfWar"].immediateUpdate = SyncFogOptions
AdvancedOptions["fogOfWarFadeout"].immediateUpdate = SyncFogOptions
AdvancedOptions["fogOfWarOpacity"].immediateUpdate = SyncFogOptions
AdvancedOptions["fogOfWarGrayness"].immediateUpdate = SyncFogOptions

MoveAdvancedOptionToCategory(kGameCategory, "alien_weaponslots")
MoveAdvancedOptionToCategory(kGameCategory, "autopickup")
MoveAdvancedOptionToCategory(kGameCategory, "autopickupbetter")
MoveAdvancedOptionToCategory(kGameCategory, "hitsounds_aoe")
MoveAdvancedOptionToCategory(kGameCategory, "drawviewmodel")
MoveAdvancedOptionToCategory(kGameCategory, "drawviewmodel_m")
MoveAdvancedOptionToCategory(kGameCategory, "drawviewmodel_exo")
MoveAdvancedOptionToCategory(kGameCategory, "drawviewmodel_a")
MoveAdvancedOptionToCategory(kGameCategory, "drawviewmodel_skulk")
MoveAdvancedOptionToCategory(kGameCategory, "drawviewmodel_gorge")
MoveAdvancedOptionToCategory(kGameCategory, "drawviewmodel_lerk")
MoveAdvancedOptionToCategory(kGameCategory, "drawviewmodel_fade")
MoveAdvancedOptionToCategory(kGameCategory, "drawviewmodel_onos")

AdvancedOptions["fadeCrouchMode"] =
{
	label = Locale.ResolveString("OPTION_FADE_CROUCH") .. ": ",
	tooltip = Locale.ResolveString("OPTION_FADE_CROUCH_TOOLTIP"),
	category = kGameCategory,

	guiType = "dropdown",
	optionPath = "fade_crouch_mode",
	optionType = "string",
	default = "auto",
	choices =
	{
		Locale.ResolveString("OPTION_FADE_CROUCH_HOLD"),
		Locale.ResolveString("OPTION_FADE_CROUCH_TOGGLE"),
		Locale.ResolveString("OPTION_FADE_CROUCH_AUTO"),
	},
	optionValues = { "hold", "toggle", "auto" },

	immediateUpdate = function(self)
		if Fade then
			Fade.kCrouchMode = self:GetValue()
		end
	end,
}

MoveAdvancedOptionToCategory(kGeneralCategory, "castermode")
MoveAdvancedOptionToCategory(kGeneralCategory, "deathstats")

MoveAdvancedOptionToCategory("HUD", "hitindicator")
MoveAdvancedOptionToCategory("HUD", "crosshairscale")
MoveAdvancedOptionToCategory("HUD", "reloadindicator")
MoveAdvancedOptionToCategory("HUD", "reloadindicatorcolor")

MoveAdvancedOptionToCategory(kCommanderCategory, "marinecommselect")
MoveAdvancedOptionToCategory(kCommanderCategory, "commqueue_playeronly")
MoveAdvancedOptionToCategory(kCommanderCategory, "researchtimetooltip")
MoveAdvancedOptionToCategory(kCommanderCategory, "commhighlight")
MoveAdvancedOptionToCategory(kCommanderCategory, "commhighlightcolor")
MoveAdvancedOptionToCategory(kCommanderCategory, "commhotkeylabels")
