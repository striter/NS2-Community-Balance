-- ======= Copyright (c) 2019, Unknown Worlds Entertainment, Inc. All rights reserved. =======
--
-- lua/menu2/MenuData.lua
--
--    Created by:   Trevor Harris (trevor@naturalselection2.com)
--
--    All menu-related content should be defined in this file.
--
-- ========= For more information, visit us at http://www.unknownworlds.com =====================

Script.Load("lua/Fog.lua")

MenuData = {}
Script.Load("lua/menu2/MenuDataUtils.lua")


            --------------------------------
            -- MENU BACKGROUND CINEMATICS --
            --------------------------------

Script.Load("lua/menu2/MenuBackgrounds.lua")

            ---------------------------
            -- MENU BACKGROUND MUSIC --
            ---------------------------

MenuData.AddMenuMusic(
{
    name = "eclipseRemix",
    localeString = "MENU_MUSIC_ECLIPSE_REMIX",
    musicPath = "sound/NS2.fev/Eclipse Remix Menu",
})

MenuData.AddMenuMusic(
{
    name = "exo",
    localeString = "MENU_MUSIC_EXO",
    musicPath = "sound/NS2.fev/Exo (Original Music) Menu",
})

MenuData.AddMenuMusic(
{
    name = "beta",
    localeString = "MENU_MUSIC_BETA",
    musicPath = "sound/NS2.fev/Beta Menu",
})

MenuData.AddMenuMusic(
{
    name = "ns1",
    localeString = "MENU_MUSIC_NS1",
    musicPath = "sound/NS2.fev/NS1 Menu",
})

MenuData.AddMenuMusic(
{
    name = "frontiersmen",
    localeString = "MENU_MUSIC_FRONTIERSMEN",
    musicPath = "sound/NS2.fev/Frontiersmen Menu",
})


            ------------------------
            -- MENU CONFIGURATION --
            ------------------------

MenuData.Config = {}


            ------------------
            -- OPTIONS MENU --
            ------------------

MenuData.Config.OptionsMenu = {}

-- Traditional Chinese was removed in build 345 and the game runs in English for a saved "zhTW";
-- left as it is, the language dropdown has no entry to show.
if Client.GetOptionString("locale", "enUS") == "zhTW" then
    Client.SetOptionString("locale", "enUS")
end

local function DoResetAllOptionsPopup()
    CreateGUIObject("popup", GUIMenuPopupSimpleMessage, nil,
    {
        title = Locale.ResolveString("OPTIONS_RESET_ALL"),
        message = Locale.ResolveString("OPTIONS_RESET_ALL_POPUP_MESSAGE"),
        buttonConfig =
        {
            {
                name = "confirmResetAll",
                params =
                {
                    label = Locale.ResolveString("ADVANCED_OPTION_RESET_POPUP_BUTTON_RESET"),
                },
                callback = function(popup)
                    popup:Close()
                    Shared.ConsoleCommand("resetoptions mods")
                end,
            },
            GUIPopupDialog.CancelButton,
        },
    })
end


            --------------------------------
            -- OPTIONS MENU - GENERAL TAB --
            --------------------------------

MenuData.Config.OptionsMenu.General = MenuData.CreateExtendedOptionsLayout
{
    checksChildren =
    {
        -- SHOW HINTS
        {
            name = "showHints",
            class = OP_TT_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = "showHints",
                optionType = "bool",
                default = true,
                tooltip = Locale.ResolveString("OPTION_SHOW_HINTS"),

                immediateUpdate = function(self, value)

                    if Client then
                        Client.kHintsEnabled = value
                    end

                end
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("SHOW_HINTS")},
            },
        },
        
        -- SHOW DAMAGE NUMBERS
        {
            name = "showDamageNumbers",
            class = OP_TT_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = "drawDamage",
                optionType = "bool",
                default = true,
                tooltip = Locale.ResolveString("OPTION_DRAW_DAMAGE"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("DAMAGE_NUMBERS")},
            },
        },


        -- SHOW HEALTH BARS
        {
            name = "showHealthBars",
            class = OP_TT_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = "enemyHealth",
                optionType = "bool",
                default = true,
                tooltip = Locale.ResolveString("OPTION_ENEMY_HEALTH"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("ENEMY_HEALTH_BARS")},
            },
        },
        
        
        
    },
    
    regularChildren =
    {
        -- LANGUAGE
        {
            name = "language",
            class = OP_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "locale",
                optionType = "string",
                default = "enUS",
                autoRestart = true, -- need to restart client to load selected language.
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("LANGUAGE")..": "},
                {"Choices",
                    {
                        { value = "enUS", displayString = Locale.ResolveString("ENGLISH") },
                        { value = "bgBG", displayString = Locale.ResolveString("BULGARIAN") },
                        { value = "hrHR", displayString = Locale.ResolveString("CROATIAN") },
                        { value = "zhCN", displayString = Locale.ResolveString("CHINESE_SIMPLIFIED") },
                        { value = "csCS", displayString = Locale.ResolveString("CZECH") },
                        { value = "daDK", displayString = Locale.ResolveString("DANISH") },
                        { value = "nlNL", displayString = Locale.ResolveString("DUTCH") },
                        { value = "fiFI", displayString = Locale.ResolveString("FINNISH") },
                        { value = "frFR", displayString = Locale.ResolveString("FRENCH") },
                        { value = "deDE", displayString = Locale.ResolveString("GERMAN") },
                        { value = "itIT", displayString = Locale.ResolveString("ITALIAN") },
                        { value = "jaJA", displayString = Locale.ResolveString("JAPANESE") },
                        { value = "koKR", displayString = Locale.ResolveString("KOREAN") },
                        { value = "noNO", displayString = Locale.ResolveString("NORWEGIAN") },
                        { value = "plPL", displayString = Locale.ResolveString("POLISH") },
                        { value = "ptBR", displayString = Locale.ResolveString("PORTUGUESE") },
                        { value = "roRO", displayString = Locale.ResolveString("ROMANIAN") },
                        { value = "ruRU", displayString = Locale.ResolveString("RUSSIAN") },
                        { value = "rsRS", displayString = Locale.ResolveString("SERBIAN") },
                        { value = "esES", displayString = Locale.ResolveString("SPANISH") },
                        { value = "swSW", displayString = Locale.ResolveString("SWEDISH") },
                    },
                },
            },
        },
        
        -- NICKNAME (group of options)
        {
            name = "nicknameOptionGroup",
            class = GUIListLayout,
            params =
            {
                orientation = "vertical",
            },
            properties =
            {
                {"FrontPadding", 0},
                {"BackPadding", 0},
                {"Spacing", 32},
            },
            
            children =
            {
                -- USE STEAM PERSONA
                {
                    name = "useAlternateNickname",
                    class = OP_TT_Checkbox,
                    params =
                    {
                        useResetButton = true,
                        optionPath = kNicknameOverrideKey,
                        optionType = "bool",
                        default = false,
                        tooltip = Locale.ResolveString("MENU_TOOLTIP_ALTERNATE_NICKNAME"),
                        alternateSetter =
                            function(value)
                                Client.SetOptionBoolean(kNicknameOverrideKey, value)
                                UpdatePlayerNicknameFromOptions()
                            end,
                        immediateUpdate =
                            function(self, value)
                                Client.SetOptionBoolean(kNicknameOverrideKey, value)
                                UpdatePlayerNicknameFromOptions()
                            end,
                    },
                    
                    properties =
                    {
                        {"Label", Locale.ResolveString("NS2NICKNAME")..": "},
                    },
                },
                
                -- NICKNAME
                {
                    name = "nickname",
                    class = OP_TT_Expandable_Text,
                    params =
                    {
                        useResetButton = true,
                        optionPath = kNicknameOptionsKey,
                        optionType = "string",
                        default = "New Player",
                        
                        expansionMargin = 4, -- prevent outer stroke effect from being cropped away.
                        
                        tooltip = Locale.ResolveString("MENU_TOOLTIP_ALTERNATE_NICKNAME"),
                    },
                    
                    properties =
                    {
                        {"Label", Locale.ResolveString("NICKNAME")..": "},
                        {"MaxCharacterCount", 20},
                    },
                    
                    postInit =
                    {
                        -- Handle expansion.
                        function(self)
                            self:HookEvent(GetOptionsMenu():GetOptionWidget("useAlternateNickname"), "OnValueChanged",
                            function(self, value)
                                self:SetExpanded(value)
                            end)
                            self:SetExpanded(GetOptionsMenu():GetOptionWidget("useAlternateNickname"):GetValue())
                        end,
                        
                        -- Inform the GUILocalPlayerProfileData whenever there is a change to the player name.
                        function(self)
                            self:HookEvent(self, "OnValueChanged", function(self2)
                                -- Only update when reverting changes, not on every character change during edit
                                if not self:GetEditing() then
                                    GetLocalPlayerProfileData():SetPlayerName(self2:GetValue())
                                end
                            end)
                        end,
                        
                        -- Update nickname when editing changes.
                        function(self)
                            self:HookEvent(self, "OnEditEnd", function(self2)
                                SetNickName(self2:GetValue())
                            end)
                        end
                    },
                },
            },
        },

        -- FOV GROUP
        {
            name = "fovGroup",
            class = GUIListLayout,
            params =
            {
                orientation = "vertical",
            },

            properties =
            {
                {"FrontPadding", 0},
                {"BackPadding", 0},
                {"Spacing", 32},
            },

            children =
            {
                -- ENABLE/DISABLE TEAM SPECIFIC FOV
                {
                    name = "fovTeamSpecific",
                    class = OP_TT_Checkbox,
                    params =
                    {
                        useResetButton = true,
                        optionPath = "CHUD_FOVPerTeam",
                        optionType = "bool",
                        default = false,

                        immediateUpdate = function()
                            if ApplyFOVOptions then
                                ApplyFOVOptions()
                            end
                        end,

                        tooltip = Locale.ResolveString("OPTION_PERTEAM_FOV_TOOLTIP")
                    },

                    properties =
                    {
                        {"Label", Locale.ResolveString("OPTION_PERTEAM_FOV")},
                    },
                },

                -- FOV ADJUST
                {
                    name = "fovAdjust",
                    class = OP_TT_Expandable_Number,
                    params =
                    {
                        useResetButton = true,
                        optionPath = "fov-adjustment",
                        optionType = "float",
                        default = 10,

                        immediateUpdate = function(self)
                            if ApplyFOVOptions then
                                ApplyFOVOptions()
                            end
                        end,

                        minValue = 0,
                        maxValue = 20,
                        decimalPlaces = 1,

                        tooltip = Locale.ResolveString("FOV_ADJUSTMENT_TOOLTIP"),
                    },

                    properties =
                    {
                        {"Label", Locale.ResolveString("FOV_ADJUSTMENT")..": "},
                    },

                    postInit =
                    {
                        function(self)
                            self:HookEvent(GetOptionsMenu():GetOptionWidget("fovTeamSpecific"), "OnValueChanged",
                                    function(self, value)
                                        self:SetExpanded(not value)
                                    end)

                            self:SetExpanded(not GetOptionsMenu():GetOptionWidget("fovTeamSpecific"):GetValue())
                        end,
                    }
                },

                -- FOV MARINE TEAM
                {
                    name = "fovMarineTeam",
                    class = OP_TT_Expandable_Number,
                    params =
                    {
                        useResetButton = true,
                        optionPath = "CHUD_FOV_M",
                        optionType = "float",
                        default = 0,

                        minValue = 0,
                        maxValue = 20,

                        immediateUpdate = function()
                            if ApplyFOVOptions then
                                ApplyFOVOptions()
                            end
                        end,

                        tooltip = Locale.ResolveString("OPTION_FOV_MARINE_TOOLTIP")
                    },

                    properties =
                    {
                        {"Label", Locale.ResolveString("OPTION_FOV_MARINE")..": "},
                    },

                    postInit =
                    {
                        function(self)
                            self:HookEvent(GetOptionsMenu():GetOptionWidget("fovTeamSpecific"), "OnValueChanged",
                                    function(self, value)
                                        self:SetExpanded(value)
                                    end)
                            self:SetExpanded(GetOptionsMenu():GetOptionWidget("fovTeamSpecific"):GetValue())
                        end,
                    }
                },

                -- FOV ALIEN TEAM
                {
                    name = "fovAlienTeam",
                    class = OP_TT_Expandable_Number,
                    params =
                    {
                        useResetButton = true,
                        optionPath = "CHUD_FOV_A",
                        optionType = "float",
                        default = 0,

                        minValue = 0,
                        maxValue = 20,

                        immediateUpdate = function()
                            if ApplyFOVOptions then
                                ApplyFOVOptions()
                            end
                        end,

                        tooltip = Locale.ResolveString("OPTION_FOV_ALIEN_TOOLTIP")
                    },

                    properties =
                    {
                        {"Label", Locale.ResolveString("OPTION_FOV_ALIEN")..": "},
                    },

                    postInit =
                    {
                        function(self)
                            self:HookEvent(GetOptionsMenu():GetOptionWidget("fovTeamSpecific"), "OnValueChanged",
                                    function(self, value)
                                        self:SetExpanded(value)
                                    end)
                            self:SetExpanded(GetOptionsMenu():GetOptionWidget("fovTeamSpecific"):GetValue())
                        end,
                    }
                },
            }
        },
        
        -- MINIMAP ZOOM
        {
            name = "minimapZoom",
            class = OP_TT_Number,
            params =
            {
                useResetButton = true,
                optionPath = "minimap-zoom",
                optionType = "float",
                default = 0.75,
                
                immediateUpdate = function(self)
                    local oldValue = Client.GetOptionFloat("minimap-zoom", 0.75)
                    local value = self:GetValue()
                    Client.SetOptionFloat("minimap-zoom", value)
                    if SafeRefreshMinimapZoom then SafeRefreshMinimapZoom() end
                    Client.SetOptionFloat("minimap-zoom", oldValue)
                end,
                
                minValue = 0,
                maxValue = 1,
                decimalPlaces = 2,
                
                tooltip = Locale.ResolveString("MINIMAP_ZOOM_TOOLTIP"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("MINIMAP_ZOOM")..": "},
            },
        },
        

        -- HUD DETAIL
        {
            name = "hudDetail",
            class = OP_TT_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "hudmode",
                optionType = "int",
                default = 1,
                
                immediateUpdate = function(self)
                    if Client and Client.SetHudDetail then
                        Client.SetHudDetail(self:GetValue())
                        GetMainMenu():UpdateGridVisiblity()
                    end
                end,
                
                tooltip = Locale.ResolveString("HUD_DETAIL_TOOLTIP"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("HUD_DETAIL")..": "},
                {"Choices",
                    {
                        { value = 1, displayString = Locale.ResolveString("HIGH") },
                        { value = 2, displayString = Locale.ResolveString("LOW") },
                        { value = 3, displayString = Locale.ResolveString("MINIMAL") },
                    }
                },
            },
        },
        
        -- MENU BACKGROUND
        {
            name = "menuBackground",
            class = OP_Choice,
            params = 
            {
                useResetButton = true,
                -- Not going to bother migrating this option.  Menu background options are now string values.
                optionPath = "menu/menuBackgroundName",
                optionType = "string",
                default = "default",
                autoRestart = true,
            },
            
            properties = 
            {
                {"Label", Locale.ResolveString("MENU_BACKGROUND")..": "},
                {"Choices", MenuBackgrounds.GetMenuBackgroundChoices()},
            },
        },
        
        -- MENU MUSIC
        {
            name = "menuMusic",
            class = OP_Choice,
            params =
            {
                useResetButton = true,
                -- Not going to bother migrating this option.  Menu music options are now string values.
                optionPath = "menu/menuMusicName",
                optionType = "string",
                default = "random",
                autoRestart = true,     --FIXME Why does this need to restart the MainVM? it should not
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("MENU_MUSIC")..": "},
                {"Choices", MenuData.GetMenuMusicChoices()},
            },
        },

        --[[
        -- RESOURCE LOADING
        {
            name = "resourceLoading",
            class = OP_TT_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "system/resourceLoading",
                optionType = "int",
                default = 1,
                
                tooltip = Locale.ResolveString("OPTION_RESOURCE_LOADING_TOOLTIP"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("OPTION_RESOURCE_LOADING")..": "},
                {"Choices",
                    {
                        { value = 1, displayString = Locale.ResolveString("LOW") },
                        { value = 2, displayString = Locale.ResolveString("MEDIUM") },
                        { value = 3, displayString = Locale.ResolveString("HIGH") },
                    },
                },
            },
        },
        --]]
    },

    extendedChildren =
    {
        {
            name = "openControlsButton",
            class = GUIMenuButton,

            properties =
            {
                {"Label", Locale.ResolveString("CONTROLS")}
            },

            postInit = function(createdObj)

                createdObj:HookEvent(createdObj, "OnPressed",
                function()
                    GetOptionsMenu():SetSubScreenActive("Controls", false)
                end)

            end,
        },

        {
            name = "resetAllOptionsButton",
            class = GUIMenuButton,

            properties =
            {
                {"Label", Locale.ResolveString("OPTIONS_RESET_ALL")}
            },

            postInit = function(createdObj)

                GetOptionsMenu():RegisterOptionWidget(createdObj)
                createdObj:HookEvent(createdObj, "OnPressed", DoResetAllOptionsPopup)

            end,
        },
    },
}


            ---------------------------------
            -- OPTIONS MENU - CONTROLS TAB --
            ---------------------------------

MenuData.Config.OptionsMenu.Controls = MenuData.CreateControlsLayout
{
    -- Controls menu is split into two halves: regular controls, and commander controls.
    
    -- REGULAR CONTROLS
    leftChildren =
    {
        { -- FIELD PLAYER BINDINGS Header
            name = "bindingsDivider",
            class = GUIMenuDividerWidget,
            params =
            {
                font = MenuStyle.kOptionGroupHeadingFont,
            },
            properties =
            {
                {"Label", Locale.ResolveString("FIELD_PLAYER_BINDINGS")},
            },
            postInit = function(self) self:AlignTop() end,
        },
        
        { -- INVERT MOUSE
            name = "invertMouse",
            class = OP_TT_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = kInvertedMouseOptionsKey,
                optionType = "bool",
                default = false,
                
                tooltip = Locale.ResolveString("INVERT_MOUSE_TOOLTIP"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("INVERT_MOUSE")},
            },
        },

        { -- MOUSE ACCELERATION ENABLED/DISABLED
            name = "mouseAcceleration",
            class = OP_TT_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = "input/mouse/acceleration",
                optionType = "bool",
                default = false,

                immediateUpdate = function(self)
                    local oldValue = Client.GetOptionBoolean("input/mouse/acceleration", false)
                    local value = self:GetValue()
                    Client.SetOptionBoolean("input/mouse/acceleration", value)
                    Input_SyncInputOptions()
                    Client.SetOptionBoolean("input/mouse/acceleration", oldValue)
                end,

                tooltip = Locale.ResolveString("MOUSE_ACCELERATION_TOOLTIP"),
            },

            properties =
            {
                {"Label", Locale.ResolveString("MOUSE_ACCELERATION")},
            },
        },

        { -- MOUSE ACCELERATION AMOUNT
            name = "accelerationAmount",
            class = OP_TT_Expandable_Number,
            params =
            {
                useResetButton = true,
                optionPath = "input/mouse/acceleration-amount",
                optionType = "float",
                default = 1.0,

                immediateUpdate = function(self)
                    local oldValue = Client.GetOptionFloat("input/mouse/acceleration-amount", 1.0)
                    local value = self:GetValue()
                    Client.SetOptionFloat("input/mouse/acceleration-amount", value)
                    Input_SyncInputOptions()
                    Client.SetOptionFloat("input/mouse/acceleration-amount", oldValue)
                end,

                minValue = 1,
                maxValue = 1.4,
                decimalPlaces = 2,

                expansionMargin = 4, -- prevent outer stroke effect from being cropped away.

                tooltip = Locale.ResolveString("ACCELERATION_AMOUNT_TOOLTIP"),
            },

            properties =
            {
                {"Label", Locale.ResolveString("ACCELERATION_AMOUNT")},
            },

            postInit =
            {
                function(self)
                    self:HookEvent(GetOptionsMenu():GetOptionWidget("mouseAcceleration"), "OnValueChanged",
                            function(self, value)
                                self:SetExpanded(value)
                            end)
                    self:SetExpanded(GetOptionsMenu():GetOptionWidget("mouseAcceleration"):GetValue())
                end,
            },
        },

        { -- TEAM SPECIFIC MOUSE SENSITIVITY ENABLED/DISABLED
            name = "perTeamSensitivity",
            class = OP_TT_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = "CHUD_SensitivityPerTeam",
                optionType = "bool",
                default = false,

                immediateUpdate = function()

                    if ApplySensitivityOptions then
                        ApplySensitivityOptions()
                    end

                end,

                tooltip = Locale.ResolveString("OPTION_PERTEAM_SENSITIVITY_TOOLTIP")
            },

            properties =
            {
                {"Label", Locale.ResolveString("OPTION_PERTEAM_SENSITIVITY")},
            },
        },

        { -- LIFEFORM SPECIFIC MOUSE SENSITIVITY ENABLED/DISABLED
            name = "perLifeformSensitivity",
            class = OP_TT_Expandable_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = "CHUD_SensitivityPerLifeform",
                optionType = "bool",
                default = false,

                immediateUpdate = function()

                    if ApplySensitivityOptions then
                        ApplySensitivityOptions()
                    end

                end,

                tooltip = Locale.ResolveString("OPTION_PERLIFEFORM_SENSITIVITY_TOOLTIP"),
            },

            properties =
            {
                {"Label", Locale.ResolveString("OPTION_PERLIFEFORM_SENSITIVITY")},
            },

            postInit =
            {
                function(self)
                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perTeamSensitivity"), "OnValueChanged",
                            function(self, value)
                                self:SetExpanded(value)
                            end)
                    self:SetExpanded(GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue())
                end,
            }
        },
        
        { -- MOUSE SENSITIVITY
            name = "mouseSensitivity",
            class = OP_TT_Expandable_Number,
            params =
            {
                useResetButton = true,
                optionPath = "input/mouse/sensitivity",
                optionType = "float",
                default = kDefaultSensitivity,
                
                minValue = 0.01,
                maxValue = 20.0,
                decimalPlaces = 2,

                immediateUpdate = function()

                    if ApplySensitivityOptions then
                        ApplySensitivityOptions()
                    end

                end,

                tooltip = Locale.ResolveString("MOUSE_SENSITIVITY_TOOLTIP")
            },

            properties =
            {
                {"Label", Locale.ResolveString("MOUSE_SENSITIVITY")},
            },

            postInit =
            {
                function(self)

                    -- Hide regular mouse sensitivity if per team sens is enabled.
                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perTeamSensitivity"), "OnValueChanged",
                            function(self, value)
                                self:SetExpanded(not value)
                            end)

                    self:SetExpanded(not GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue())
                end
            },

        },

        { -- MARINE MOUSE SENSITIVITY
            name = "marineSensitivity",
            class = OP_TT_Expandable_Number,
            params =
            {
                useResetButton = true,
                optionPath = "CHUD_Sensitivity_M",
                optionType = "float",
                default = kDefaultSensitivity,

                immediateUpdate = function()

                    if ApplySensitivityOptions then
                        ApplySensitivityOptions()
                    end

                end,

                minValue = 0.01,
                maxValue = 20.0,
                decimalPlaces = 2,

                tooltip = Locale.ResolveString("OPTION_MARINETEAM_SENSITIVITY_TOOLTIP")
            },

            properties =
            {
                {"Label", Locale.ResolveString("OPTION_MARINETEAM_SENSITIVITY")},
            },

            postInit =
            {
                function(self)
                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perTeamSensitivity"), "OnValueChanged",
                            function(self, value)
                                self:SetExpanded(value)
                            end)
                    self:SetExpanded(GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue())
                end,
            },
        },

        { -- ALIEN MOUSE SENSITIVITY
            name = "alienSensitivity",
            class = OP_TT_Expandable_Number,
            params =
            {
                useResetButton = true,
                optionPath = "CHUD_Sensitivity_A",
                optionType = "float",
                default = kDefaultSensitivity,

                immediateUpdate = function()

                    if ApplySensitivityOptions then
                        ApplySensitivityOptions()
                    end

                end,

                minValue = 0.01,
                maxValue = 20.0,
                decimalPlaces = 2,

                tooltip = Locale.ResolveString("OPTION_ALEINTEAM_SENSITIVITY_TOOLTIP")
            },

            properties =
            {
                {"Label", Locale.ResolveString("OPTION_ALEINTEAM_SENSITIVITY")},
            },

            postInit =
            {
                function(self)
                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perTeamSensitivity"), "OnValueChanged",
                            function(self, value)

                                local perLifeForm = GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"):GetValue()
                                self:SetExpanded(value and not perLifeForm)
                            end)

                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"), "OnValueChanged",
                            function(self, value)

                                local perTeam = GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue()
                                self:SetExpanded(perTeam and not value)
                            end)

                    local perLifeForm = GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"):GetValue()
                    self:SetExpanded(GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue() and not perLifeForm)
                end,
            },
        },

        { -- SKULK MOUSE SENSITIVITY
            name = "skulkSensitivity",
            class = OP_TT_Expandable_Number,
            params =
            {
                useResetButton = true,
                optionPath = "CHUD_Sensitivity_Skulk",
                optionType = "float",
                default = kDefaultSensitivity,

                immediateUpdate = function()

                    if ApplySensitivityOptions then
                        ApplySensitivityOptions()
                    end

                end,

                minValue = 0.01,
                maxValue = 20.0,
                decimalPlaces = 2,

                tooltip = Locale.ResolveString("OPTION_SKULK_SENSITIVITY_TOOLTIP")
            },

            properties =
            {
                {"Label", Locale.ResolveString("OPTION_SKULK_SENSITIVITY")},
            },

            postInit =
            {
                function(self)
                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"), "OnValueChanged",
                            function(self, value)
                                local perTeam = GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue()
                                self:SetExpanded(value and perTeam)
                            end)

                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perTeamSensitivity"), "OnValueChanged",
                            function(self, value)
                                local perLifeform = GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"):GetValue()
                                self:SetExpanded(value and perLifeform)
                            end)

                    local perTeam = GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue()
                    self:SetExpanded(GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"):GetValue() and perTeam)
                end,
            },
        },

        { -- GORGE MOUSE SENSITIVITY
            name = "gorgeSensitivity",
            class = OP_TT_Expandable_Number,
            params =
            {
                useResetButton = true,
                optionPath = "CHUD_Sensitivity_Gorge",
                optionType = "float",
                default = kDefaultSensitivity,

                immediateUpdate = function()

                    if ApplySensitivityOptions then
                        ApplySensitivityOptions()
                    end

                end,

                minValue = 0.01,
                maxValue = 20.0,
                decimalPlaces = 2,

                tooltip = Locale.ResolveString("OPTION_GORGE_SENSITIVITY_TOOLTIP")
            },

            properties =
            {
                {"Label", Locale.ResolveString("OPTION_GORGE_SENSITIVITY")},
            },

            postInit =
            {
                function(self)
                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"), "OnValueChanged",
                            function(self, value)
                                local perTeam = GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue()
                                self:SetExpanded(value and perTeam)
                            end)

                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perTeamSensitivity"), "OnValueChanged",
                            function(self, value)
                                local perLifeform = GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"):GetValue()
                                self:SetExpanded(value and perLifeform)
                            end)

                    local perTeam = GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue()
                    self:SetExpanded(GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"):GetValue() and perTeam)
                end,
            },
        },

        { -- LERK MOUSE SENSITIVITY
            name = "lerkSensitivity",
            class = OP_TT_Expandable_Number,
            params =
            {
                useResetButton = true,
                optionPath = "CHUD_Sensitivity_Lerk",
                optionType = "float",
                default = kDefaultSensitivity,

                immediateUpdate = function()

                    if ApplySensitivityOptions then
                        ApplySensitivityOptions()
                    end

                end,

                minValue = 0.01,
                maxValue = 20.0,
                decimalPlaces = 2,

                tooltip = Locale.ResolveString("OPTION_LERK_SENSITIVITY_TOOLTIP")
            },

            properties =
            {
                {"Label", Locale.ResolveString("OPTION_LERK_SENSITIVITY")},
            },

            postInit =
            {
                function(self)
                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"), "OnValueChanged",
                            function(self, value)
                                local perTeam = GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue()
                                self:SetExpanded(value and perTeam)
                            end)

                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perTeamSensitivity"), "OnValueChanged",
                            function(self, value)
                                local perLifeform = GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"):GetValue()
                                self:SetExpanded(value and perLifeform)
                            end)

                    local perTeam = GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue()
                    self:SetExpanded(GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"):GetValue() and perTeam)
                end,
            },
        },

        { -- FADE MOUSE SENSITIVITY
            name = "fadeSensitivity",
            class = OP_TT_Expandable_Number,
            params =
            {
                useResetButton = true,
                optionPath = "CHUD_Sensitivity_Fade",
                optionType = "float",
                default = kDefaultSensitivity,

                immediateUpdate = function()

                    if ApplySensitivityOptions then
                        ApplySensitivityOptions()
                    end

                end,

                minValue = 0.01,
                maxValue = 20.0,
                decimalPlaces = 2,

                tooltip = Locale.ResolveString("OPTION_FADE_SENSITIVITY_TOOLTIP")
            },

            properties =
            {
                {"Label", Locale.ResolveString("OPTION_FADE_SENSITIVITY")},
            },

            postInit =
            {
                function(self)
                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"), "OnValueChanged",
                            function(self, value)
                                local perTeam = GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue()
                                self:SetExpanded(value and perTeam)
                            end)

                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perTeamSensitivity"), "OnValueChanged",
                            function(self, value)
                                local perLifeform = GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"):GetValue()
                                self:SetExpanded(value and perLifeform)
                            end)

                    local perTeam = GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue()
                    self:SetExpanded(GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"):GetValue() and perTeam)
                end,
            },
        },

        { -- ONOS MOUSE SENSITIVITY
            name = "onosSensitivity",
            class = OP_TT_Expandable_Number,
            params =
            {
                useResetButton = true,
                optionPath = "CHUD_Sensitivity_Onos",
                optionType = "float",
                default = kDefaultSensitivity,

                immediateUpdate = function()

                    if ApplySensitivityOptions then
                        ApplySensitivityOptions()
                    end

                end,

                minValue = 0.01,
                maxValue = 20.0,
                decimalPlaces = 2,

                tooltip = Locale.ResolveString("OPTION_ONOS_SENSITIVITY_TOOLTIP")
            },

            properties =
            {
                {"Label", Locale.ResolveString("OPTION_ONOS_SENSITIVITY")},
            },

            postInit =
            {
                function(self)
                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"), "OnValueChanged",
                            function(self, value)
                                local perTeam = GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue()
                                self:SetExpanded(value and perTeam)
                            end)

                    self:HookEvent(GetOptionsMenu():GetOptionWidget("perTeamSensitivity"), "OnValueChanged",
                            function(self, value)
                                local perLifeform = GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"):GetValue()
                                self:SetExpanded(value and perLifeform)
                            end)

                    local perTeam = GetOptionsMenu():GetOptionWidget("perTeamSensitivity"):GetValue()
                    self:SetExpanded(GetOptionsMenu():GetOptionWidget("perLifeformSensitivity"):GetValue() and perTeam)
                end,
            },
        },
        
        { -- BINDINGS DIVIDER
            name = "bindingsDivider",
            class = GUIMenuDividerWidget,
            properties =
            {
                {"Label", Locale.ResolveString("BINDINGS")},
            },
        },
        
        -- MOVEMENT GROUP
        MenuData.CreateExpandableKeybindGroup
        {
            name = "movementGroup",
            label = "MOVEMENT",
            params =
            {
                open = true, -- default this group to open so it looks less empty on this side.
            },
            children =
            {
                { -- MOVE FORWARD
                    name = "moveForward",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/MoveForward",
                        optionType = "string",
                        default = "W",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_MOVE_FORWARD")},
                    },
                },
                
                { -- STRAFE LEFT
                    name = "moveLeft",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/MoveLeft",
                        optionType = "string",
                        default = "A",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_MOVE_LEFT")},
                    },
                },
                
                { -- MOVE BACKWARD
                    name = "moveBackward",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/MoveBackward",
                        optionType = "string",
                        default = "S",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_MOVE_BACKWARD")},
                    },
                },
                
                { -- STRAFE RIGHT
                    name = "moveRight",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/MoveRight",
                        optionType = "string",
                        default = "D",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_MOVE_RIGHT")},
                    },
                },
                
                { -- JUMP
                    name = "jump",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/Jump",
                        optionType = "string",
                        default = "Space",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_JUMP")},
                    },
                },
                
                { -- MOVE SPECIAL
                    name = "moveSpecial",
                    class = OP_TT_Keybind,
                    params =
                    {
                        optionPath = "input/MovementModifier",
                        optionType = "string",
                        default = "LeftShift",
                        
                        bindGroup = "general",
                        
                        tooltip = Locale.ResolveString("BINDINGS_MOVEMENT_SPECIAL_TOOLTIP"),
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_MOVEMENT_SPECIAL")},
                    },
                },
                
                { -- CROUCH
                    name = "crouch",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/Crouch",
                        optionType = "string",
                        default = "LeftControl",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_CROUCH")},
                    },
                },
            },
        },
        
        -- COMBAT & INTERACTION GROUP
        MenuData.CreateExpandableKeybindGroup
        {
            name = "combatAndInteractionGroup",
            label = "COMBAT_AND_INTERACTION",
            children =
            {
                { -- PRIMARY ATTACK
                    name = "primaryAttack",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/PrimaryAttack",
                        optionType = "string",
                        default = "MouseButton0",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_PRIMARY_ATTACK")},
                    },
                },
                
                { -- SECONDARY ATTACK
                    name = "secondaryAttack",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/SecondaryAttack",
                        optionType = "string",
                        default = "MouseButton1",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_SECONDARY_ATTACK")},
                    },
                },
                
                { -- TERTIARY ATTACK
                    name = "tertiaryAttack",
                    class = OP_TT_Keybind,
                    params =
                    {
                        optionPath = "input/TertiaryAttack",
                        optionType = "string",
                        default = "B",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_TERTIARY_ATTACK")},
                        {"Tooltip", Locale.ResolveString("BINDINGS_TERTIARY_ATTACK_TT")},
                    },
                },
                
                { -- RELOAD
                    name = "reload",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/Reload",
                        optionType = "string",
                        default = "R",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_RELOAD")},
                    },
                },
                
                { -- USE
                    name = "use",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/Use",
                        optionType = "string",
                        default = "E",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_USE")},
                    },
                },
                
                { -- FLASHLIGHT
                    name = "flashlight",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/ToggleFlashlight",
                        optionType = "string",
                        default = "F",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_FLASHLIGHT")},
                    },
                },
                
                { -- DROP WEAPON
                    name = "dropWeapon",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/Drop",
                        optionType = "string",
                        default = "G",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_DROP_WEAPON_/_EJECT")},
                    },
                },
                
                { -- NEXT WEAPON
                    name = "nextWeapon",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/SelectNextWeapon",
                        optionType = "string",
                        default = "MouseWheelUp",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_NEXT_WEAPON")},
                    },
                },
                
                { -- PREVIOUS WEAPON
                    name = "prevWeapon",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/SelectPrevWeapon",
                        optionType = "string",
                        default = "MouseWheelDown",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_PREVIOUS_WEAPON")},
                    },
                },
                
                { -- WEAPON SLOT 1
                    name = "weaponSlot1",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/Weapon1",
                        optionType = "string",
                        default = "1",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_WEAPON_#1")},
                    },
                },
                
                { -- WEAPON SLOT 2
                    name = "weaponSlot2",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/Weapon2",
                        optionType = "string",
                        default = "2",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_WEAPON_#2")},
                    },
                },
                
                { -- WEAPON SLOT 3
                    name = "weaponSlot3",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/Weapon3",
                        optionType = "string",
                        default = "3",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_WEAPON_#3")},
                    },
                },
                
                { -- WEAPON SLOT 4
                    name = "weaponSlot4",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/Weapon4",
                        optionType = "string",
                        default = "4",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_WEAPON_#4")},
                    },
                },
                
                { -- WEAPON SLOT 5
                    name = "weaponSlot5",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/Weapon5",
                        optionType = "string",
                        default = "5",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_WEAPON_#5")},
                    },
                },
                
                { -- QUICK SWITCH
                    name = "quickSwitch",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/QuickSwitch",
                        optionType = "string",
                        default = "V",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_QUICK_SWITCH")},
                    },
                },
                
                { -- EVOLVE MENU
                    name = "evolveMenu",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/Buy",
                        optionType = "string",
                        default = "B",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_BUY/EVOLVE_MENU")},
                    },
                },
                
                { -- EVOLVE LAST UPGRADES
                    name = "evolveLast",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/LastUpgrades",
                        optionType = "string",
                        default = "None",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_EVOLVE_LAST_UPGRADES")},
                    },
                },
            },
        },
        
        -- COMMUNICATION & INFORMATION GROUP
        MenuData.CreateExpandableKeybindGroup
        {
            name = "communicationAndInformationGroup",
            label = "COMMUNICATION_AND_INFORMATION",
            children =
            {
                { -- REQUEST HEALTH
                    name = "requestHealth",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/RequestHealth",
                        optionType = "string",
                        default = "Q",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_REQUEST_HEALING_/_MEDPACK")},
                    },
                },
                
                { -- REQUEST AMMO
                    name = "requestAmmo",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/RequestAmmo",
                        optionType = "string",
                        default = "Z",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_REQUEST_AMMO_/_ENZYME")},
                    },
                },
                
                { -- REQUEST ORDER
                    name = "requestOrder",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/RequestOrder",
                        optionType = "string",
                        default = "H",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_REQUEST_ORDER")},
                    },
                },
                
                { -- SHOW MAP
                    name = "showMap",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/ShowMap",
                        optionType = "string",
                        default = "C",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_SHOW_MAP")},
                    },
                },
                
                { -- PING LOCATION
                    name = "pingLocation",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/PingLocation",
                        optionType = "string",
                        default = "MouseButton2",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_PING_LOCATION")},
                    },
                },
                
                { -- SHOW SCOREBOARD
                    name = "scoreboard",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/Scoreboard",
                        optionType = "string",
                        default = "Tab",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_SCOREBOARD")},
                    },
                },
                
                { -- PUSH TO TALK
                    name = "pushToTalk",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/VoiceChat",
                        optionType = "string",
                        default = "LeftAlt",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_PUSH_TO_TALK")},
                    },
                },
                
                { -- EVERYBODY TEXT CHAT
                    name = "everybodyTextChat",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/TextChat",
                        optionType = "string",
                        default = "Return",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_EVERYBODY_TEXT_CHAT")},
                    },
                },
                
                { -- TEAM-ONLY TEXT CHAT
                    name = "teamOnlyTextChat",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/TeamChat",
                        optionType = "string",
                        default = "Y",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_TEAM_CHAT")},
                    },
                },
                
                { -- TECH TREE
                    name = "showTechTree",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/ShowTechMap",
                        optionType = "string",
                        default = "J",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_SHOW_TECH_TREE")},
                    },
                },
                
                { -- TAUNT
                    name = "taunt",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/Taunt",
                        optionType = "string",
                        default = "T",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_TAUNT")},
                    },
                },
                
                { -- TOGGLE MINIMAP NAME VISIBILITY
                    name = "toggleMinimapNameVisibility",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/ToggleMinimapNames",
                        optionType = "string",
                        default = "None",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_TOGGLE_MINIMAP_NAMES")},
                    },
                },
                
                { -- VOICEOVER MENU
                    name = "voiceoverMenu",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/RequestMenu",
                        optionType = "string",
                        default = "X",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_VOICEOVER_MENU")},
                    },
                },
                
                { -- REQUEST WELD
                    name = "requestWeld",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/RequestWeld",
                        optionType = "string",
                        default = "None",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_REQUEST_WELD")},
                    },
                },
                
                { -- MARINE - COVERING YOU
                    name = "marineCoveringYou",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/VoiceOverCovering",
                        optionType = "string",
                        default = "None",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_VOICE_COVERING")},
                    },
                },
                
                { -- MARINE - FOLLOW ME
                    name = "marineFollowMe",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/VoiceOverFollowMe",
                        optionType = "string",
                        default = "None",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_VOICE_FOLLOW")},
                    },
                },
                
                { -- MARINE - HOSTILES
                    name = "marineHostiles",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/VoiceOverHostiles",
                        optionType = "string",
                        default = "None",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_VOICE_HOSTILES")},
                    },
                },
                
                { -- ACKNOWLEDGED CHUCKLE
                    name = "acknowledgedChuckle",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/VoiceOverAcknowledged",
                        optionType = "string",
                        default = "None",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_VOICE_ACKOWLEDGED")},
                    },
                },
            },
        },
        
        -- MISCELLANEOUS GROUP
        MenuData.CreateExpandableKeybindGroup
        {
            name = "miscGroup",
            label = "MISCELLANEOUS",
            children =
            {
                { -- TOGGLE CONSOLE
                    name = "toggleConsole",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/ToggleConsole",
                        optionType = "string",
                        default = "Grave",
                        
                        bindGroup = "general",

                        -- Don't allow users to use LMB for console.  This prevents them from ever
                        -- clicking again.
                        disabledKeys = {InputKey.MouseButton0},
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_TOGGLE_CONSOLE")},
                    },
                },
                
                { -- READY ROOM
                    name = "goToReadyRoom",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/ReadyRoom",
                        optionType = "string",
                        default = "F4",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_GO_TO_READY_ROOM")},
                    },
                },

                { -- MARINE TEAM
                    name = "goToMarineTeam",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/JoinMarines",
                        optionType = "string",
                        default = "F5",

                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("JOIN_MARINES")},
                    },
                },

                { -- ALIEN TEAM
                    name = "goToAlienTeam",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/JoinAliens",
                        optionType = "string",
                        default = "F6",

                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("JOIN_ALIENS")},
                    },
                },

                { -- SPECTATOR
                    name = "goToSpectatorTeam",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/JoinSpectate",
                        optionType = "string",
                        default = "F7",

                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("JOIN_SPECTATE")},
                    },
                },
                
                { -- VOTE YES
                    name = "voteYes",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/VoteYes",
                        optionType = "string",
                        default = "F1",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_VOTE_YES")},
                    },
                },
                
                { -- VOTE NO
                    name = "voteNo",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/VoteNo",
                        optionType = "string",
                        default = "F2",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_VOTE_NO")},
                    },
                },
                
                { -- HELP SCREEN
                    name = "helpScreen",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/HelpScreen",
                        optionType = "string",
                        default = "F3",
                        
                        bindGroup = "general",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("HELP_SCREEN")},
                    },
                },
                
                { -- PROFILE PAUSE
                    name = "profilePause",
                    class = OP_TT_Keybind,
                    params =
                    {
                        optionPath = "input/ProfilePause",
                        optionType = "string",
                        default = "Space",
                        
                        -- Used to be hard-coded to space long ago, which conflicted with jumping.
                        -- since this is a little-used feature, I'm putting this behind its own
                        -- group so that it never conflicts with anything.
                        bindGroup = "profile",

                        tooltip = Locale.ResolveString("PROFILE_PAUSE_TOOLTIP"),
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("PROFILE_PAUSE")},
                    },
                },
            },
        },
    },
    
    -- COMMANDER CONTROLS
    rightChildren =
    {
        { -- COMMANDER BINDINGS Header
            name = "bindingsDivider",
            class = GUIMenuDividerWidget,
            params =
            {
                font = MenuStyle.kOptionGroupHeadingFont,
            },
            properties =
            {
                {"Label", Locale.ResolveString("COMMANDER_BINDINGS")},
            },
            postInit = function(self) self:AlignTop() end,
        },
        
        { -- SHIFT KEY ROTATES BLUEPRINTS
            name = "blueprintRotationShiftKey",
            class = OP_TT_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = "isp_shift_enabled",
                optionType = "bool",
                default = true,
                tooltip = Locale.ResolveString("OPTION_BLUEPRINT_ROTATION_SHIFT_KEY"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("BLUEPRINT_ROTATION_SHIFT_KEY")},
            },
        },
        
        MenuData.CreateExpandableKeybindGroup
        {
            name = "commanderGrid",
            label = "COMMANDER_GRID",
            
            children =
            {
                { -- COMMANDER BINDINGS GRID
                    name = "commanderKeybindGrid",
                    class = GUIMenuCommanderKeybindGrid,
                    
                    properties =
                    {
                        {"ResetButtonLabel", Locale.ResolveString("COMMANDER_BINDINGS_GRID_RESET")},
                    },
                },
            },
        },
        
        { -- NON-GRID COMMANDER BINDINGS.
            name = "layout",
            class = GUIListLayout,
            params =
            {
                orientation = "vertical",
            },
            properties =
            {
                {"FrontPadding", 32},
                {"BackPadding", 32},
                {"Spacing", 0},
            },
            postInit = 
            {
                SyncParentContentsSizeToLayout,
            },
            children =
            {
                { -- GO TO PREVIOUS LOCATION
                    name = "commGoToPrevLocation",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/PreviousLocationCom",
                        optionType = "string",
                        default = "None",
                        
                        bindGroup = "commander",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("COMBINDINGS_GO_TO_PREVIOUS_LOCATION")},
                    },
                },
                
                { -- ZOOM IN
                    name = "commZoomIn",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/OverHeadZoomIncrease",
                        optionType = "string",
                        default = "MouseWheelUp",
                        
                        bindGroup = "commander",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("COMBINDINGS_OVERHEAD_ZOOM_INCREASE")},
                    },
                },
                
                { -- ZOOM OUT
                    name = "commZoomOut",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/OverHeadZoomDecrease",
                        optionType = "string",
                        default = "MouseWheelDown",
                        
                        bindGroup = "commander",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("COMBINDINGS_OVERHEAD_ZOOM_DECREASE")},
                    },
                },
                
                { -- RESET ZOOM
                    name = "commResetZoom",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/OverHeadZoomReset",
                        optionType = "string",
                        default = "None",
                        
                        bindGroup = "commander",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("COMBINDINGS_OVERHEAD_ZOOM_RESET")},
                    },
                },
                
                { -- MOVEMENT OVERRIDE
                    name = "commMovementOverride",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/MovementModifierCom",
                        optionType = "string",
                        default = "LeftShift",
                        
                        bindGroup = "commander",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("COMBINDINGS_MOVEMENT_SPECIAL")},
                    },
                },
                
                -- TODO Hook this up in-game.  Currently, this is hard-coded to space.
                --[=[
                { -- GO TO LAST ALERT
                    name = "commGoToAlert",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/LastAlertCom",
                        optionType = "string",
                        default = "Space",
                        
                        bindGroup = "commander",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("COMBINDINGS_GO_TO_ALERT")},
                    },
                },
                --]=]
                
                { -- COMMANDER SHOW MAP
                    name = "commShowMap",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/ShowMapCom",
                        optionType = "string",
                        default = "C",
                        
                        inheritFrom = "showMap",
                        bindGroup = "commander",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("COMBINDINGS_SHOW_MAP")},
                    },
                },
                
                { -- COMMANDER PUSH TO TALK
                    name = "commPushToTalk",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/VoiceChatCom",
                        optionType = "string",
                        default = "LeftAlt",
                        
                        inheritFrom = "pushToTalk",
                        bindGroup = "commander",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_PUSH_TO_TALK")},
                    },
                },
                
                { -- COMMANDER EVERYBODY TEXT CHAT
                    name = "commEverybodyTextChat",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/TextChatCom",
                        optionType = "string",
                        default = "Return",
                        
                        inheritFrom = "everybodyTextChat",
                        bindGroup = "commander",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_EVERYBODY_TEXT_CHAT")},
                    },
                },
                
                { -- COMMANDER TEAM-ONLY TEXT CHAT
                    name = "commTeamOnlyTextChat",
                    class = OP_Keybind,
                    params =
                    {
                        optionPath = "input/TeamChatCom",
                        optionType = "string",
                        default = "Y",
                        
                        inheritFrom = "teamOnlyTextChat",
                        bindGroup = "commander",
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("BINDINGS_TEAM_CHAT")},
                    },
                },
            },
        },
    },
}


            -----------------------------
            -- OPTIONS MENU - MODS TAB --
            -----------------------------

MenuData.Config.OptionsMenu.Mods =
{
    name = "modsCategoryDisplayBox",
    class = GUIMenuCategoryDisplayBox,
    postInit =
    {
        -- Add field to options menu, for easy access.
        function(self) GetOptionsMenu().modsCategoryDisplayBox = self end,
        
        -- Sync to parent size.
        function(self) self:HookEvent(self:GetParent(), "OnSizeChanged", self.SetSize) end,
    }
}


            ---------------------------------
            -- OPTIONS MENU - GRAPHICS TAB --
            ---------------------------------

local function GetUpscalerQualityChoices(technique)
    local choices = {}
    for _, quality in ipairs(Render_GetUpscalerQualities(technique)) do
        table.insert(choices, { value = quality, displayString = Locale.ResolveString("UPSCALING_QUALITY_" .. string.upper(quality)) })
    end
    return choices
end

local function GetUpscalerTechniqueChoices()
    local choices = { { value = "off", displayString = Locale.ResolveString("OFF") } }
    if Client.GetSupportsUpscaling then
        for _, technique in ipairs({ "fsr1", "fsr2", "dlss" }) do
            if Client.GetSupportsUpscaling(technique) then
                table.insert(choices, { value = technique, displayString = Locale.ResolveString("UPSCALING_" .. string.upper(technique)) })
            end
        end
    end
    return choices
end

local function ApplyUpscalerOptionsFromWidgets()
    local technique = GetOptionsMenu():GetOptionWidget("upscaling")
    local quality = GetOptionsMenu():GetOptionWidget("upscalerQuality")
    if not (technique and quality) then return end
    local mode = technique:GetValue()
    if mode ~= "off" then mode = mode .. "_" .. quality:GetValue() end
    local sharpness = GetOptionsMenu():GetOptionWidget("upscalerSharpness")
    Render_ApplyUpscaling(mode, sharpness and sharpness:GetValue())
end

-- Keyed by option widget name. Texture quality, anti-aliasing, anisotropic filtering and light
-- quality are left out on purpose: players pick those by taste, not for framerate.
local kGraphicsPresets =
{
    low =
    {
        shadows = true, bloom = false, ambientOcclusion = false, reflections = false,
        atmospherics = false, fog = "off", particleQuality = "low", refractionQuality = "low",
        infestation = "minimal",
    },
    medium =
    {
        shadows = true, bloom = false, ambientOcclusion = false, reflections = false,
        atmospherics = true, fog = "low", particleQuality = "low", refractionQuality = "low",
        infestation = "rich",
    },
    high =
    {
        shadows = true, bloom = true, ambientOcclusion = true, reflections = true,
        atmospherics = true, fog = "high", particleQuality = "high", refractionQuality = "high",
        infestation = "rich",
    },
}

MenuData.Config.OptionsMenu.Graphics = MenuData.CreateDefaultOptionsLayout
{
    checksChildren =
    {
        -- SHADOWS
        {
            name = "shadows",
            class = OP_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/display/shadows",
                optionType = "bool",
                default = true,
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    Client.SetRenderSetting("shadows", tostring(value))
                end,
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("SHADOWS")},
            },
        },
        
        -- BLOOM
        {
            name = "bloom",
            class = OP_TT_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/display/bloom_new",
                optionType = "bool",
                default = true,
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    Client.SetRenderSetting("bloom", tostring(value))
                end,
                
                tooltip = Locale.ResolveString("BLOOM_TOOLTIP"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("BLOOM")},
            },
        },
        
        -- ANISOTROPIC FILTERING
        {
            name = "anisotropicFiltering",
            class = OP_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/display/anisotropic-filtering",
                optionType = "bool",
                default = true,
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    Shared.ConsoleCommand("r_anisotropic "..tostring(value))
                end,
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("AF")},
            },
        },
        
        -- REFLECTIONS
        {
            name = "reflections",
            class = OP_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/reflections",
                optionType = "bool",
                default = false,
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    Client.SetRenderSetting("reflections", tostring(value))
                end,
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("REFLECTIONS")},
            },
        },

        -- AMBIENT OCCLUSION
        {
            name = "ambientOcclusion",
            class = OP_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = kAmbientOcclusionOptionsKey,
                optionType = "bool",
                default = true,
                immediateUpdate = function(self)
                    Client.SetRenderSetting("ambient_occlusion", tostring(self:GetValue()))
                end,
                
                tooltip = Locale.ResolveString("AMBIENT_OCCLUSION_TOOLTIP"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("AMBIENT_OCCLUSION") },
            },
        },
    },
    
    regularChildren =
    {

        -- PRESET
        {
            name = "graphicsPreset",
            class = OP_TT_Choice,
            params =
            {
                alternateGetter = function() return "custom" end,
                alternateSetter = function() end,

                tooltip = Locale.ResolveString("GRAPHICS_PRESET_TOOLTIP"),
            },

            properties =
            {
                {"Label", Locale.ResolveString("GRAPHICS_PRESET")..": "},
                {"Choices",
                    {
                        { value = "custom", displayString = Locale.ResolveString("GRAPHICS_PRESET_CUSTOM") },
                        { value = "low", displayString = Locale.ResolveString("LOW") },
                        { value = "medium", displayString = Locale.ResolveString("MEDIUM") },
                        { value = "high", displayString = Locale.ResolveString("HIGH") },
                    },
                },
            },

            postInit = function(self)
                self:HookEvent(self, "OnValueChanged",
                    function(_, value)
                        local preset = kGraphicsPresets[value]
                        if not preset or GetOptionsMenu().applyingChanges then
                            return
                        end
                        self.applyingPreset = true
                        for name, presetValue in pairs(preset) do
                            local widget = GetOptionsMenu():GetOptionWidget(name)
                            if widget then
                                widget:SetValue(presetValue)
                                if not self.presetWidgetsHooked then
                                    self:HookEvent(widget, "OnValueChanged",
                                        function(self)
                                            if not self.applyingPreset then
                                                self:SetValue("custom")
                                            end
                                        end)
                                end
                            end
                        end
                        self.presetWidgetsHooked = true
                        self.applyingPreset = false
                    end)
            end,
        },

        -- DISPLAY / MONITOR
        {
            name = "display",
            class = OP_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/display/display",
                optionType = "int",
                default = 0,
                reloadGraphicsOptions = true,
                revertGraphicsOptions = true, -- reload on revert.
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("DISPLAY")..": "},
                {"Choices", MenuData.GetDisplayChoices()},
            },
            
            postInit =
            {
                function(self)
                    self:HookEvent(GetGlobalEventDispatcher(), "OnDisplayChanged",
                        function(self, newDisplay, oldDisplay)
                            self:SetValue(newDisplay)
                        end)
                end
            },
        },
        
        -- RESOLUTION
        {
            name = "resolution",
            class = OP_Choice,
            params =
            {
                alternateSetter = MenuData.SetResolution,
                alternateGetter = MenuData.GetResolution,
                reloadGraphicsOptions = true,
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("RESOLUTION")..": "},
                {"Choices", MenuData.GetResolutionChoices()},
            },
        },
        
        -- WINDOW MODE
        {
            name = "windowMode",
            class = OP_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/display/window-mode",
                optionType = "string",
                default = "fullscreen",
                reloadGraphicsOptions = true,
                revertGraphicsOptions = true,
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("WINDOW_MODE")..": "},
                {"Choices", MenuData.GetWindowModeChoices() }
            },
            
            postInit =
            {
                function(self)
                    -- Update widget's value if the user changes fullscreen mode (eg alt+enter).
                    self:HookEvent(GetGlobalEventDispatcher(), "OnOptionsChanged",
                        function(self)
                            SetWidgetValueFromOption(self)
                        end)
                end
            },
        },
        
        -- VSYNC
        {
            name = "vsync",
            class = OP_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/display/display-buffering",
                optionType = "int",
                default = 0,
                reloadGraphicsOptions = true,
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("VSYNC")..": "},
                {"Choices",
                    {
                        { value = 0, displayString = Locale.ResolveString("DISABLED") },
                        { value = 1, displayString = Locale.ResolveString("DOUBLE_BUFFERED") },
                        { value = 2, displayString = Locale.ResolveString("TRIPLE_BUFFERED") },
                    },
                },
            },
        },

        -- MAX FPS
        {
            name = "maxFps",
            class = OP_TT_Number,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/maxfps",
                optionType = "int",
                default = 240,

                minValue = 30,
                maxValue = 1000,
                decimalPlaces = 0,

                reloadGraphicsOptions = true,

                tooltip = Locale.ResolveString("MAXFPS_TOOLTIP"),
            },

            properties =
            {
                {"Label", Locale.ResolveString("MAX_FPS")..": "},
            },

        },

        -- LOW LATENCY (NVIDIA Reflex / AMD Anti-Lag 2)
        {
            name = "lowLatency",
            class = OP_TT_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/low-latency",
                optionType = "string",
                default = "off",

                tooltip = Locale.ResolveString("OPTION_LOW_LATENCY_TOOLTIP"),
            },

            properties =
            {
                {"Label", Locale.ResolveString("OPTION_LOW_LATENCY")..": "},
                {"Choices",
                    {
                        { value = "off",   displayString = Locale.ResolveString("DISABLED") },
                        { value = "on",    displayString = Locale.ResolveString("ENABLED") },
                        { value = "boost", displayString = Locale.ResolveString("OPTION_LOW_LATENCY_BOOST") },
                    },
                },
            },
        },
        
        -- TEXTURE QUALITY
        {
            name = "textureQuality",
            class = OP_TT_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/display/quality",
                optionType = "int",
                default = 2,
                immediateUpdate = function(self)
                    local oldValue = Client.GetOptionInteger("graphics/display/quality", 2)
                    local value = self:GetValue()
                    Client.SetOptionInteger("graphics/display/quality", value)
                    Client.ReloadGraphicsOptions()
                    
                    -- Texture settings are loaded on the next frame, so we have to delay the
                    -- reset by 1 frame.  Do this by creating a timed callback for 0 seconds.
                    self:AddTimedCallback(
                    function(self)
                        Client.SetOptionInteger("graphics/display/quality", oldValue)
                    end, 0.1)
                end,
                
                tooltip = Locale.ResolveString("OPTION_TEXTUREQUALITY"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("TEXTURE_QUALITY")..": "},
                {"Choices",
                    {
                        { value = 0, displayString = Locale.ResolveString("LOW") },
                        { value = 1, displayString = Locale.ResolveString("MEDIUM") },
                        { value = 2, displayString = Locale.ResolveString("HIGH") },
                    },
                },
            },
        },

        -- ANTIALIASING
        {
            name = "antialiasing",
            class = OP_TT_Expandable_Choice,
            params =
            {
                expansionMargin = 4,
                useResetButton = true,
                optionPath = kAntiAliasingOptionsKey,
                optionType = "string",
                default = "fxaa",
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    Client.SetRenderSetting("anti_aliasing", value)
                end,
                
                tooltip = Locale.ResolveString("OPTION_ANTI_ALIASING"),
            },
    
            properties =
            {
                {"Label", Locale.ResolveString("ANTI_ALIASING")},
                {"Choices",
                    {
                        { value = "taa",  displayString = Locale.ResolveString("TAA"),  },
                        { value = "fxaa", displayString = Locale.ResolveString("FXAA"), },
                        { value = "off",  displayString = Locale.ResolveString("OFF"),  },
                    },
                },
            },
            
            postInit = function(self)
                
                -- Switch choice from "taa" to "off" if the user is not running DX11.  Also, remove
                -- the "taa" choice if they are not running dx11.
                if Client.GetRenderDeviceName() ~= "D3D11" then
                    
                    -- Switch off antialiasing if the user had taa selected and is running in DX9.
                    if self:GetValue() == "taa" then
                        self:SetValue("off")
                        GetOptionsMenu():RemoveOptionWidgetFromChangedSet(self)
                        Client.SetOptionString(self.optionPath, self:GetValue())
                    end
                    
                    local choices = self:GetChoices()
                    local changed = false
                    for i=#choices, 1, -1 do
                        if choices[i].value == "taa" then
                            table.remove(choices, i)
                            changed = true
                        end
                    end
                    if changed then
                        self:SetChoices(choices)
                    end
                    
                end
    
                -- Ensure the value is set correctly (can be mismatched if user has just switched to
                -- DX11 from DX9, would say "TAA" even though FXAA was being used).
                Client.SetRenderSetting("anti_aliasing", self:GetValue())
                
                -- Fix bad/old values of antialiasing (eg from previous build where it was either
                -- true or false.
                if self:GetValue() ~= "taa" and self:GetValue() ~= "fxaa" and self:GetValue() ~= "off" then
                    self:SetValue("taa")
                    GetOptionsMenu():RemoveOptionWidgetFromChangedSet(self)
                    Client.SetOptionString(self.optionPath, self:GetValue())
                end
                
            end,
        },

        -- UPSCALING
        {
            name = "upscaling",
            class = OP_TT_Choice,
            params =
            {
                useResetButton = true,
                optionPath = kUpscalerOptionsKey,
                optionType = "string",
                default = "off",
                alternateGetter = function()
                    return (Render_GetUpscalingSelection())
                end,
                immediateUpdate = function(self)
                    local technique = self:GetValue()
                    local quality = GetOptionsMenu():GetOptionWidget("upscalerQuality")
                    if quality then
                        quality:SetChoices(GetUpscalerQualityChoices(technique))
                        if not GetOptionsMenu().applyingChanges then
                            quality:SetValue("quality")
                        end
                    end
                    ApplyUpscalerOptionsFromWidgets()
                end,

                tooltip = Locale.ResolveString("OPTION_UPSCALING"),
            },

            properties =
            {
                {"Label", Locale.ResolveString("UPSCALING")..": "},
                {"Choices", GetUpscalerTechniqueChoices()},
            },

            postInit = function(self)
                local valid = false
                for _, choice in ipairs(self:GetChoices()) do
                    if choice.value == self:GetValue() then
                        valid = true
                        break
                    end
                end
                if not valid then
                    self:SetValue("off")
                    GetOptionsMenu():RemoveOptionWidgetFromChangedSet(self)
                end

                -- The engine turns anti-aliasing off itself for the temporal upscalers.
                local function UpdateAntiAliasingExpanded(value)
                    local aa = GetOptionsMenu():GetOptionWidget("antialiasing")
                    if aa then
                        aa:SetExpanded(value ~= "fsr2" and value ~= "dlss")
                    end
                end
                self:HookEvent(self, "OnValueChanged", function(_, value) UpdateAntiAliasingExpanded(value) end)
                UpdateAntiAliasingExpanded(self:GetValue())
            end,
        },

        -- PARTICLE QUALITY
        {
            name = "particleQuality",
            class = OP_TT_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/display/particles",
                optionType = "string",
                default = "low",
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    Client.SetRenderSetting("particles", value)
                end,
                
                tooltip = Locale.ResolveString("OPTION_PARTICLE_QUALITY_TOOLTIP"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("PARTICLE_QUALITY")..": "},
                {"Choices",
                    {
                        { value = "high", displayString = Locale.ResolveString("HIGH") },
                        { value = "low",  displayString = Locale.ResolveString("LOW") },
                    },
                },
            },
        },
        
        -- UPSCALING QUALITY
        {
            name = "upscalerQuality",
            class = OP_TT_Expandable_Choice,
            params =
            {
                useResetButton = true,
                optionPath = kUpscalerQualityOptionsKey,
                optionType = "string",
                default = "quality",
                alternateGetter = function()
                    local _, quality = Render_GetUpscalingSelection()
                    return quality ~= "" and quality or "quality"
                end,
                immediateUpdate = function(self)
                    ApplyUpscalerOptionsFromWidgets()
                end,

                expansionMargin = 4,
                tooltip = Locale.ResolveString("OPTION_UPSCALING_QUALITY"),
            },

            properties =
            {
                {"Label", Locale.ResolveString("UPSCALING_QUALITY")..": "},
            },

            postInit =
            {
                function(self)
                    local technique = GetOptionsMenu():GetOptionWidget("upscaling")
                    local function Update(value)
                        self:SetExpanded(value ~= "off")
                    end
                    self:HookEvent(technique, "OnValueChanged", function(_, value) Update(value) end)
                    Update(technique:GetValue())

                    local choices = GetUpscalerQualityChoices(technique:GetValue())
                    self:SetChoices(choices)
                    local valid = false
                    for _, choice in ipairs(choices) do
                        if choice.value == self:GetValue() then
                            valid = true
                            break
                        end
                    end
                    if not valid then
                        self:SetValue("quality")
                        GetOptionsMenu():RemoveOptionWidgetFromChangedSet(self)
                    end
                end,
            },
        },

        -- REFRACTION QUALITY
        {
            name = "refractionQuality",
            class = OP_TT_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/refractionQuality",
                optionType = "string",
                default = "high",
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    Client.SetRenderSetting("refraction_quality", tostring(value))
                end,

                tooltip = Locale.ResolveString("OPTION_REFRACTION_QUALITY_TOOLTIP"),
            },
    
            properties =
            {
                {"Label", Locale.ResolveString("REFRACTION_QUALITY")},
                {"Choices",
                    {
                        { value = "high",  displayString = Locale.ResolveString("HIGH"),  },
                        { value = "low", displayString = Locale.ResolveString("LOW"), },
                    },
                },
            },
        },
        
        -- UPSCALING SHARPNESS
        {
            name = "upscalerSharpness",
            class = OP_TT_Expandable_Number,
            params =
            {
                useResetButton = true,
                optionPath = kUpscalerSharpnessOptionsKey,
                optionType = "float",
                default = kUpscalerDefaultSharpness,
                immediateUpdate = function(self)
                    ApplyUpscalerOptionsFromWidgets()
                end,

                minValue = 0,
                maxValue = 1,
                decimalPlaces = 2,

                expansionMargin = 4,
                tooltip = Locale.ResolveString("OPTION_UPSCALING_SHARPNESS"),
            },

            properties =
            {
                {"Label", Locale.ResolveString("UPSCALING_SHARPNESS")..": "},
            },

            postInit =
            {
                function(self)
                    local technique = GetOptionsMenu():GetOptionWidget("upscaling")
                    local function Update(value)
                        self:SetExpanded(value ~= "off")
                    end
                    self:HookEvent(technique, "OnValueChanged", function(_, value) Update(value) end)
                    Update(technique:GetValue())
                    ApplyUpscalerOptionsFromWidgets()
                end,
            },
        },
        
        -- DECAL LIFETIME
        {
            name = "decalLifeTime",
            class = OP_TT_Number,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/decallifetime",
                optionType = "float",
                default = 0.2,
                
                immediateUpdate = function(self)
                    if Client and Client.SetDefaultDecalLifetime then
                        Client.SetDefaultDecalLifetime(self:GetValue() * kDecalMaxLifetime)
                    end
                end,
                
                minValue = 0,
                maxValue = 1,
                decimalPlaces = 2,
                
                tooltip = Locale.ResolveString("DECAL_LIFETIME_TOOLTIP"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("DECAL")..": "},
            },
        },
        
        -- LIGHT QUALITY
        {
            name = "lightQuality",
            class = OP_TT_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/lightQuality",
                optionType = "int",
                default = 2,
                immediateUpdate = function(self)
                    -- Hack... Set option to the new value temporarily so player gets a preview, then
                    -- call updates that use that new option, then reset the option without updating.
                    local value = self:GetValue()
                    
                    if Lights_UpdateLightMode then
                        local before = Client.GetOptionInteger("graphics/lightQuality", 2)
                        Client.SetOptionInteger("graphics/lightQuality", value)
                        
                        Lights_UpdateLightMode()
                        
                        if Client.GetIsConnected() then
                            for _, onos in ientitylist(Shared.GetEntitiesWithClassname("Onos")) do
                                onos:RecalculateShakeLightList()
                            end
                        end
                        
                        Client.SetOptionInteger("graphics/lightQuality", before)
                    end
                end,
                
                tooltip = Locale.ResolveString("OPTION_LIGHT_QUALITY"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("LIGHT_QUALITY")..": "},
                {"Choices",
                    {
                        { value = 2, displayString = Locale.ResolveString("HIGH") },
                        { value = 1, displayString = Locale.ResolveString("LOW") },
                        { value = 0, displayString = Locale.ResolveString("MINIMAL") },
                    },
                },
            },
        },
    
        -- FOG
        {
            name = "fog",
            class = OP_TT_Choice,
            params =
            {
                useResetButton = true,
                optionPath = GetFogOptionPath(),
                optionType = GetFogOptionType(),
                default = GetFogDefaultValue(),
                immediateUpdate = UpdateFogVisibility,
        
                tooltip = Locale.ResolveString("OPTION_FOG_TOOLTIP"),
            },
    
            properties =
            {
                { "Value", GetFogOptionValue(), },
                { "Label", Locale.ResolveString("FOG"), },
                { "Choices",
                    {
                        { value = "high", displayString = Locale.ResolveString("HIGH"), },
                        { value = "low", displayString = Locale.ResolveString("LOW"), },
                        { value = "off", displayString = Locale.ResolveString("OFF"), },
                    },
                },
            },
        },
        
        -- ATMOSPHERICS (group of options)
        {
            name = "atmosphericsOptionGroup",
            class = GUIListLayout,
            
            params =
            {
                orientation = "vertical",
            },
            
            properties =
            {
                {"FrontPadding", 0},
                {"BackPadding", 0},
                {"Spacing", 32},
            },
            
            children =
            {
                -- ATMOSPHERICS ENABLED
                {
                    name = "atmospherics",
                    class = OP_TT_Checkbox,
                    params =
                    {
                        useResetButton = true,
                        optionPath = "graphics/display/atmospherics",
                        optionType = "bool",
                        default = true,
                        immediateUpdate = function(self)
                            local value = tostring(self:GetValue())
                            Client.SetRenderSetting("atmospherics", value)
                        end,
                        
                        tooltip = Locale.ResolveString("ATMOSPHERICS_TOOLTIP"),
                    },
                    
                    properties =
                    {
                        {"Label", Locale.ResolveString("ATMOSPHERICS")..": "},
                    },
                },
                
                -- ATMOSPHERICS DENSITY
                {
                    name = "atmoDensity",
                    class = OP_TT_Expandable_Number,
                    params =
                    {
                        useResetButton = true,
                        optionPath = "graphics/atmospheric-density",
                        optionType = "float",
                        default = kDefaultLightsAtmoDensity,
                        immediateUpdate = function(self)
                            -- Hack... Set option to the new value temporarily so player gets a
                            -- preview, then call updates that use that new option, then reset the
                            -- option without updating.
                            local oldValue = Client.GetOptionFloat("graphics/atmospheric-density", kDefaultLightsAtmoDensity)
                            local value = self:GetValue()
                            Client.SetOptionFloat("graphics/atmospheric-density", value)
                            ApplyAtmosphericDensity()
                            Client.SetOptionFloat("graphics/atmospheric-density", oldValue)
                        end,
                        
                        minValue = 0,
                        maxValue = 1,
                        decimalPlaces = 2,
                        
                        expansionMargin = 4, -- prevent outer stroke effect from being cropped away.
                        
                        tooltip = Locale.ResolveString("ATMO_DENSITY_TOOLTIP"),
                    },
                    
                    properties =
                    {
                        {"Label", Locale.ResolveString("ATMO_DENSITY")..": "},
                    },
                    
                    postInit =
                    {
                        function(self)
                            self:HookEvent(GetOptionsMenu():GetOptionWidget("atmospherics"), "OnValueChanged",
                            function(self, value)
                                self:SetExpanded(value)
                            end)
                            self:SetExpanded(GetOptionsMenu():GetOptionWidget("atmospherics"):GetValue())
                        end,
                    },
                },
                
                -- ATMOSPHERICS QUALITY
                {
                    name = "atmoQuality",
                    class = OP_TT_Expandable_Choice,
                    params =
                    {
                        useResetButton = true,
                        optionPath = "graphics/atmospheric-quality",
                        optionType = "string",
                        default = "low", -- match old value.
                        immediateUpdate = function(self)
                            local value = self:GetValue()
                            Client.SetRenderSetting("atmosphericsQuality", value)
                        end,

                        expansionMargin = 4, -- prevent outer stroke effect from being cropped away.
                    },
                    properties =
                    {
                        {"Label", Locale.ResolveString("ATMO_QUALITY")..":"},
                        {"Choices",
                            {
                                { value = "low", displayString = Locale.ResolveString("LOW"),},
                                { value = "med", displayString = Locale.ResolveString("HIGH"),},
                                { value = "high", displayString = Locale.ResolveString("EXTREME"),},
                            },
                        },
                        {"Tooltip", Locale.ResolveString("ATMO_QUALITY_TT")},
                    },
                    postInit =
                    {
                        function(self)
                            self:HookEvent(GetOptionsMenu():GetOptionWidget("atmospherics"), "OnValueChanged",
                            function(self, value)
                                self:SetExpanded(value)
                            end)
                            self:SetExpanded(GetOptionsMenu():GetOptionWidget("atmospherics"):GetValue())
                        end,
                    },
                },
            },
        },
        
        --Color Blind Modes
        {
            name = "colorBlindMode",
            class = OP_Choice,
            params = 
            {
                useResetButton = true,
                optionPath = kColorBlindOptionsKey,
                optionType = "int",
                default = 0,
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    Client.SetRenderSetting("colorblind_mode",value)
                end,
            },
            properties =
            {
                { "Label", Locale.ResolveString("COLORBLIND_MODE"), },
                { "Choices",
                    {
                        { value = 0, displayString = Locale.ResolveString("OFF"), },
                        { value = 1, displayString = Locale.ResolveString("COLORBLIND_PROTANOPIA"), },
                        { value = 2, displayString = Locale.ResolveString("COLORBLIND_DEUTERANOPIA"), },
                        { value = 3, displayString = Locale.ResolveString("COLORBLIND_TRITANOPIA"), },
                    },
                },
            },
            
        },
        
        -- INFESTATION
        {
            name = "infestation",
            class = OP_TT_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/infestation",
                optionType = "string",
                default = "rich",
                immediateUpdate = function(self)
                    -- Hack... Infestation is simply told when to update, but not at what quality.  In
                    -- order to provide the sort of "preview before applying" functionality of the new
                    -- menu we're after, we have to set the option, update infestation, then set it back
                    -- without updating infestation. :/
                    if Infestation_SyncOptions then
                        local value = self:GetValue()
                        local before = Client.GetOptionString("graphics/infestation", "rich")
                        Client.SetOptionString("graphics/infestation", value)
                        Infestation_SyncOptions()
                        Client.SetOptionString("graphics/infestation", before)
                    end
                end,
                
                tooltip = Locale.ResolveString("MENU_INFESTATION_TOOLTIP"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("MENU_INFESTATION")..": "},
                {"Choices",
                    {
                        { value = "minimal", displayString = Locale.ResolveString("MINIMAL") },
                        { value = "rich", displayString = Locale.ResolveString("RICH") },
                    },
                },
            },
        },
    
        -- GAMMA
        {
            name = "gamma",
            class = OP_Number,
            params =
            {
                useResetButton = true,
                optionPath = "graphics/display/gamma",
                optionType = "float",
                default = 2.2,
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    Client.SetRenderGammaAdjustment(value)
                end,
                
                minValue = 1.7,
                maxValue = 2.5,
                decimalPlaces = 2,
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("OPTION_GAMMA")..": "},
            },
        },

    },
}

if not (Client.GetSupportsUpscaling and Client.GetSupportsUpscaling("fsr1")) then
    local graphicsOptions = MenuData.Config.OptionsMenu.Graphics.children[1].children[2].children
    for i = #graphicsOptions, 1, -1 do
        local name = graphicsOptions[i].name
        if name == "upscaling" or name == "upscalerQuality" or name == "upscalerSharpness" then
            table.remove(graphicsOptions, i)
        end
    end
end


            ------------------------------
            -- OPTIONS MENU - SOUND TAB --
            ------------------------------

local function SyncHitSoundsFromWidgets()
    local optionsMenu = GetOptionsMenu()
    HitSounds_SyncOptions(optionsMenu:GetOptionWidget("hitSoundVolume"):GetValue(), optionsMenu:GetOptionWidget("hitSoundPitch"):GetValue())
end

MenuData.Config.OptionsMenu.Sound = MenuData.CreateDefaultOptionsLayout
{
    checksChildren =
    {
        -- MUTE ON MINIMIZE
        {
            name = "muteOnMinimize",
            class = OP_TT_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = "sound/minimized-mute",
                optionType = "bool",
                default = true,
                
                tooltip = Locale.ResolveString("SOUND_MUTE_MINIZED_TTIP"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("SOUND_MUTE_MINIZED")},
            },
        },

        -- NORMALIZE VOICE VOLUME
        {
            name = "voiceNormalize",
            class = OP_TT_Checkbox,
            params =
            {
                useResetButton = true,
                optionPath = "sound/voice-normalize",
                optionType = "bool",
                default = false,

                tooltip = Locale.ResolveString("VOICE_NORMALIZE_TOOLTIP"),
            },

            properties =
            {
                {"Label", Locale.ResolveString("VOICE_NORMALIZE")},
            },
        },
    },
    
    regularChildren =
    {
        -- OUTPUT DEVICE
        {
            name = "outputDevice",
            class = OP_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "sound/output-device",
                optionType = "string",
                default = "Default",
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    MenuData.SetOutputSoundDevice(value)
                end,
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("OUTPUT_DEVICE")..": "},
            },
            
            postInit =
            {
                -- Certain required Client functions and values are not set yet.  Need to defer
                -- setting dropdown choices until the next frame.
                function(self)
                    self:AddTimedCallback(function(self)
                        self:SetChoices(MenuData.GetOutputSoundDeviceChoices())
                    end, 0)
                end,
                
                -- Update sound device list if it changes.
                function(self)
                    self:HookEvent(GetGlobalEventDispatcher(), "OnSoundDeviceListChanged",
                        function(self)
                            self:SetChoices(MenuData.GetOutputSoundDeviceChoices())
                        end)
                end,
            },
        },
        
        {
            name = "speakerMode",
            class = OP_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "sound/speaker-mode",
                optionType = "string",
                default = "auto",
                fullRestart = true,
                tooltip = Locale.ResolveString("SOUND_SPEAKER_MODE_TTIP"),
            },

            properties =
            {
                {"Label", Locale.ResolveString("SOUND_SPEAKER_MODE")..": "},
                {"Choices",
                    {
                        { value = "auto",   displayString = Locale.ResolveString("SOUND_SPEAKER_MODE_AUTO") },
                        { value = "stereo", displayString = Locale.ResolveString("SOUND_SPEAKER_MODE_STEREO") },
                        { value = "quad",   displayString = Locale.ResolveString("SOUND_SPEAKER_MODE_QUAD") },
                        { value = "5.1",    displayString = Locale.ResolveString("SOUND_SPEAKER_MODE_51") },
                        { value = "7.1",    displayString = Locale.ResolveString("SOUND_SPEAKER_MODE_71") },
                    },
                },
            },
        },
        
        -- INPUT DEVICE
        {
            name = "inputDevice",
            class = OP_Choice,
            params =
            {
                useResetButton = true,
                optionPath = "sound/input-device",
                optionType = "string",
                default = "Default",
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    MenuData.SetInputSoundDevice(value)
                end,
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("INPUT_DEVICE")..": "},
            },
            
            postInit =
            {
                -- Certain required Client functions and values are not set yet.  Need to defer
                -- setting dropdown choices until the next frame.
                function(self)
                    self:AddTimedCallback(function(self)
                        self:SetChoices(MenuData.GetInputSoundDeviceChoices())
                    end, 0)
                end,
                
                -- Update sound device list if it changes.
                function(self)
                    self:HookEvent(GetGlobalEventDispatcher(), "OnSoundDeviceListChanged",
                        function(self)
                            self:SetChoices(MenuData.GetInputSoundDeviceChoices())
                        end)
                end,
            },
        },
        
        -- SOUND VOLUME
        {
            name = "soundVolume",
            class = OP_Number,
            params =
            {
                useResetButton = true,
                optionPath = "soundVolume",
                optionType = "int",
                default = 90,
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    Client.SetSoundVolume(value / 100)
                end,
                
                minValue = 0,
                maxValue = 100,
                decimalPlaces = 0,
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("SOUND_VOLUME")..": "},
            },
        },
        
        -- VOICE VOLUME
        {
            name = "voiceVolume",
            class = OP_TT_Number,
            params =
            {
                useResetButton = true,
                optionPath = "voiceVolume",
                optionType = "int",
                default = 90,
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    Client.SetVoiceVolume(value / 100)
                end,
                
                minValue = 0,
                maxValue = 100,
                decimalPlaces = 0,
                
                tooltip = Locale.ResolveString("VOICE_VOLUME_TOOLTIP"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("VOICE_VOLUME")..": "},
            },
        },

        -- AMBIENT VOLUME
        {
            name = "ambientVolume",
            class = OP_TT_Number,
            params =
            {
                useResetButton = true,
                optionPath = "ambientVolume",
                optionType = "int",
                default = 100,

                immediateUpdate = function(self)

                    if Client and decoda_name == "Client" then

                        local value = self:GetValue()
                        Client.kAmbientVolume = (value / 100)

                        for a = 1, #Client.ambientSoundList do
                            Client.ambientSoundList[a]:UpdateVolume()
                        end
                    end

                end,

                minValue = 20,
                maxValue = 100,
                decimalPlaces = 0,

                tooltip = Locale.ResolveString("AMBIENT_VOLUME_TOOLTIP"),
            },

            properties =
            {
                {"Label", Locale.ResolveString("AMBIENT_VOLUME")..": "},
            },
        },
        
        -- MICROPHONE RELEASE DELAY
        {
            name = "micReleaseDelay",
            class = OP_TT_Number,
            params =
            {
                useResetButton = true,
                optionPath = "recordingReleaseDelay",
                optionType = "float",
                default = 0.15,
                
                minValue = 0,
                maxValue = 1,
                decimalPlaces = 2,
                
                tooltip = Locale.ResolveString("MICROPHONE_RELEASE_DELAY_TTIP"),
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("MICROPHONE_RELEASE_DELAY")..": "},
            },
        },
        
        -- MUSIC VOLUME
        {
            name = "musicVolume",
            class = OP_Number,
            params =
            {
                useResetButton = true,
                optionPath = "musicVolume",
                optionType = "int",
                default = 80,
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    Client.SetMusicVolume(value / 100)
                end,
                
                minValue = 0,
                maxValue = 100,
                decimalPlaces = 0,
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("MUSIC_VOLUME")..": "},
            },
        },
        
        -- MICROPHONE GAIN
        {
            name = "micGain",
            class = OP_Number,
            params =
            {
                useResetButton = true,
                optionPath = "recordingGain",
                optionType = "float",
                default = 0.5,
                immediateUpdate = function(self)
                    local value = self:GetValue()
                    Client.SetRecordingGain(value)
                end,
                
                minValue = 0,
                maxValue = 1,
                decimalPlaces = 2,
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("MICROPHONE_GAIN")..": "},
            },
        },
        
        -- HIT-SOUND VOLUME
        {
            name = "hitSoundVolume",
            class = OP_Number,
            params =
            {
                useResetButton = true,
                optionPath = "hitsound-vol",
                optionType = "float",
                default = 0.25,
                
                minValue = 0,
                maxValue = 1,
                decimalPlaces = 2,

                immediateUpdate = SyncHitSoundsFromWidgets,
            },
            
            properties =
            {
                {"Label", Locale.ResolveString("HIT_SOUND_VOLUME")..": "},
            },
            
            postInit =
            {
                function(self)
                    self:HookEvent(self, "OnDragEnd", MenuData.PreviewHitSound)
                    self:HookEvent(self, "OnJump", MenuData.PreviewHitSound)
                end,
            },
        },
        
        -- MICROPHONE VOLUME VISUALIZATION
        {
            name = "micLevelViz",
            class = GUIMenuMicVolumeVisualizationWidget,
            
            properties =
            {
                {"Label", Locale.ResolveString("MICROPHONE_LEVEL")},
            },
        },

        {
            name = "micTest",
            class = GetMultiWrappedClass(GUIMenuCheckboxWidgetLabeled, {"Tooltip"}),
            params =
            {
                tooltip = Locale.ResolveString("MICROPHONE_TEST_TOOLTIP"),
            },

            properties =
            {
                {"Label", Locale.ResolveString("MICROPHONE_TEST")},
            },

            postInit =
            {
                function(self)
                    self:HookEvent(self, "OnValueChanged", function(_, value)
                        Shared.ConsoleCommand(value and "s_mictest 1" or "s_mictest 0")
                    end)
                    self:TrackRenderStatus(self.checkbox.backGraphic)
                    self:HookEvent(self, "OnRenderingStopped", function()
                        if self:GetValue() then
                            self:SetValue(false)
                        end
                    end)
                end,
            },
        },

        -- HIT-SOUND PITCH
        {
            name = "hitSoundPitch",
            class = OP_Number,
            params =
            {
                useResetButton = true,
                optionPath = "hitsound-pitch",
                optionType = "float",
                default = 0,

                minValue = -2,
                maxValue = 2,
                decimalPlaces = 1,

                tooltip = Locale.ResolveString("HIT_SOUND_PITCH_TOOLTIP"),

                immediateUpdate = SyncHitSoundsFromWidgets,
            },

            properties =
            {
                {"Label", Locale.ResolveString("HIT_SOUND_PITCH")..": "},
            },

            postInit =
            {
                function(self)
                    self:HookEvent(self, "OnDragEnd", MenuData.PreviewHitSound)
                    self:HookEvent(self, "OnJump", MenuData.PreviewHitSound)
                    self:HookEvent(self, "OnEditAccepted", MenuData.PreviewHitSound)
                end,
            },
        },
    },
}

            -------------------------------
            --      ADVANCED MENU        --
            -------------------------------

MenuData.Config.OptionsMenu.Advanced =
{
    name = "advancedCategoryDisplayBox",
    class = GUIMenuCategoryDisplayBox,
    postInit =
    {
        ---- Add field to options menu, for easy access.
        function(self) GetOptionsMenu().advancedCategoryDisplayBox = self end,

        -- Sync to parent size.
        function(self) self:HookEvent(self:GetParent(), "OnSizeChanged", self.SetSize) end,
    }
}

            -----------------------
            -- START SERVER MENU --
            -----------------------

kStartServer_ServerNameKey = "start-server/server-name"
kStartServer_PasswordKey = "start-server/password"
kStartServer_PortKey = "start-server/port"
kStartServer_MapKey = "start-server/map"
kStartServer_PlayerLimitKey = "start-server/max-players"
kStartServer_AddBotsKey = "start-server/add-bots"
kStartServer_BotSkillTierKey = "start-server/bot-skill-tier"
kStartServer_MapMod = "start-server/map-mod"
kStartServer_LoadHotfixMods = "start-server/load-hotfix-mods"

kStartServer_DefaultServerName = "Listen Server"
kStartServer_DefaultPassword = ""
kStartServer_DefaultPort = 27015
kStartServer_DefaultMap = "ns2_summit"
kStartServer_DefaultPlayerLimit = 16
kStartServer_MaxPlayerLimit = 20
kStartServer_DefaultAddBots = true

MenuData.StartServerMenu =
{
    name = "listLayout",
    class = GUIListLayout,
    params = 
    {
        orientation = "vertical",
        spacing = 64,
        frontPadding = 24,
        backPadding = 48,
    },
    
    children =
    {
        { -- Server Name
            name = "serverName",
            class = GetAutoOptionWrappedClass(GUIMenuTextEntryWidget),
            params =
            {
                label = Locale.ResolveString("SERVERBROWSER_SERVERNAME") .. ": ",
                value = "NS2 Listen Server",
                optionPath = kStartServer_ServerNameKey,
                optionType = "string",
                default = kStartServer_DefaultServerName,
                maxCharacterCount = 60, -- TODO find out if there's a proper global for max server name length.
            },
        },
        
        { -- Server Password
            name = "password",
            class = GetAutoOptionWrappedClass(GUIMenuPasswordEntryWidget),
            params =
            {
                label = Locale.ResolveString("SERVERBROWSER_CREATE_PASSWORD") .. ": ",
                maxCharacterCount = kStartServer_MaxServerPasswordLength,
                optionPath = kStartServer_PasswordKey,
                optionType = "string",
                default = kStartServer_DefaultPassword,
            },
        },
        
        { -- Port
            name = "port",
            class = GetAutoOptionWrappedClass(GUIMenuNumberEntryWidget),
            params =
            {
                label = Locale.ResolveString("SERVERBROWSER_CREATE_PORT") .. ": ",
                minValue = 0,
                maxValue = 65535,
                maxCharacterCount = 5,
                decimalPlaces = 0,
                optionPath = kStartServer_PortKey,
                optionType = "int",
                default = kStartServer_DefaultPort,
            },
        },
        
        { -- Map
            name = "map",
            class = GetAutoOptionWrappedClass(GUIMenuDropdownWidget),
            params =
            {
                ignoreDefaultAsterisk = true,
                label = Locale.ResolveString("SERVERBROWSER_MAP"),
                alternateSetter = MenuData.SetListenServerMap,
                alternateGetter = MenuData.GetListenServerMap,
            },
            postInit = 
            {
                function(self)
                    self:SetChoices(MenuData.GetMapChoices()) -- gotta do this post-load. :(
                end
            },
        },
        
        { -- Player Limit
            name = "playerLimit",
            class = GetAutoOptionWrappedClass(GUIMenuSliderEntryWidget),
            params =
            {
                useResetButton = true,
                label = Locale.ResolveString("SERVERBROWSER_CREATE_PLAYER_LIMIT"),
                minValue = 1,
                maxValue = kStartServer_MaxPlayerLimit,
                decimalPlaces = 0,
                optionPath = kStartServer_PlayerLimitKey,
                optionType = "int",
                default = kStartServer_DefaultPlayerLimit,
            },
        },
        
        { -- Add Bots
            name = "addBots",
            class = GetAutoOptionWrappedClass(GUIMenuCheckboxWidgetLabeled),
            params =
            {
                label = Locale.ResolveString("SERVERBROWSER_CREATE_ADD_BOTS"),
                optionPath = kStartServer_AddBotsKey,
                optionType = "bool",
                default = kStartServer_DefaultAddBots,
            }
        },

        { -- Bot Difficulty
            name = "botSkillTier",
            class = GetAutoOptionWrappedClass(GUIMenuDropdownWidget),
            params =
            {
                label = Locale.ResolveString("SERVERBROWSER_CREATE_BOT_DIFFICULTY"),
                optionPath = kStartServer_BotSkillTierKey,
                optionType = "int",
                default = 0,
                choices =
                {
                    { value = 0, displayString = Locale.ResolveString("SERVERBROWSER_CREATE_BOT_DIFFICULTY_AUTO") },
                    { value = 1, displayString = Locale.ResolveString("SKILLTIER_RECRUIT") },
                    { value = 2, displayString = Locale.ResolveString("SKILLTIER_FRONTIERSMAN") },
                    { value = 3, displayString = Locale.ResolveString("SKILLTIER_SQUADLEADER") },
                    { value = 4, displayString = Locale.ResolveString("SKILLTIER_VETERAN") },
                    { value = 5, displayString = Locale.ResolveString("SKILLTIER_COMMANDANT") },
                    { value = 6, displayString = Locale.ResolveString("SKILLTIER_SPECIALOPS") },
                    { value = 7, displayString = Locale.ResolveString("SKILLTIER_SANJISURVIVOR") },
                    { value = 8, displayString = Locale.ResolveString("SERVERBROWSER_CREATE_BOT_DIFFICULTY_RUTHLESS") },
                },
            },
        },

        { -- Add Bots
            name = "loadHotfixMods",
            class = GetAutoOptionWrappedClass(GUIMenuCheckboxWidgetLabeled),
            params =
            {
                label = Locale.ResolveString("SERVERBROWSER_CREATE_LOAD_HOTFIXM_MODS"),
                optionPath = kStartServer_LoadHotfixMods,
                optionType = "bool",
                default = true,
            }
        },
    },
}


            -------------------
            -- TRAINING MENU --
            -------------------

MenuData.TrainingMenu =
{
    name = "trainingCategories",
    class = GUIMenuCategoryDisplayBox,
    params =
    {
        categories =
        {
            -- WATCH INTRO
            MenuData.CreateTrainingMenuCategory
            {
                categoryName = "watchIntroEntry",
                entryLabel = Locale.ResolveString("REPLAY_INTRO_VIDEO"),
                texture = "ui/menu/training/intro_banner.dds",
                description = Locale.ResolveString("REPLAY_INTRO_VIDEO_DESCRIPTION"),
                actionButtonText = Locale.ResolveString("REPLAY_INTRO_VIDEO_ACTION"),
                actionButtonCallback = PlayIntro,
            },
    
            -- MARINE TUTORIAL
            MenuData.CreateTutorialMenuCategory
            {
                categoryName = "marineTutorial",
                entryLabel = Locale.ResolveString("PLAY_TUT1"),
                texture = "ui/menu/training/marine_banner.dds",
                description = Locale.ResolveString("PLAY_TUT1_DESCRIPTION"),
                actionButtonText = Locale.ResolveString("PLAY"),
                achievement = "First_0_6",
                actionButtonCallback = StartMarineTutorial,
            },
    
            -- ALIEN TUTORIAL
            MenuData.CreateTutorialMenuCategory
            {
                categoryName = "alienTutorial",
                entryLabel = Locale.ResolveString("PLAY_TUT2"),
                texture = "ui/menu/training/alien_banner.dds",
                description = Locale.ResolveString("PLAY_TUT2_DESCRIPTION"),
                actionButtonText = Locale.ResolveString("PLAY"),
                achievement = "First_0_7",
                actionButtonCallback = StartAlienTutorial,
            },
    
            -- MARINE COMMANDER TUTORIAL
            MenuData.CreateTutorialMenuCategory
            {
                categoryName = "marineCommanderTutorial",
                entryLabel = Locale.ResolveString("PLAY_TUT3"),
                texture = "ui/menu/training/commander_banner.dds",
                description = Locale.ResolveString("PLAY_TUT3_DESCRIPTION"),
                actionButtonText = Locale.ResolveString("PLAY"),
                achievement = "First_0_8",
                actionButtonCallback = StartMarineCommanderTutorial,
            },
    
            -- ALIEN COMMANDER TUTORIAL
            MenuData.CreateTutorialMenuCategory
            {
                categoryName = "alienCommanderTutorial",
                entryLabel = Locale.ResolveString("PLAY_TUT4"),
                texture = "ui/menu/training/alien_commander_banner.dds",
                description = Locale.ResolveString("PLAY_TUT4_DESCRIPTION"),
                actionButtonText = Locale.ResolveString("PLAY"),
                achievement = "First_0_9",
                actionButtonCallback = StartAlienCommanderTutorial,
            },
        },
    },
}


            ---------------------
            -- CHALLENGES MENU --
            ---------------------

MenuData.ChallengesMenu =
{
    name = "trainingCategories",
    class = GUIMenuCategoryDisplayBox,
    params =
    {
        categories =
        {
            -- SKULK CHALLENGE
            MenuData.CreateChallengesMenuCategory
            {
                categoryName = "skulkChallenge",
                entryLabel = Locale.ResolveString("PLAY_SKULK_CHALLENGE"),
                texture = "ui/menu/training/skulk_challenge_banner.dds",
                description = Locale.ResolveString("TUT_SKULK_CHALLENGE_TOOLTIP"),
                actionButtonText = Locale.ResolveString("PLAY"),
                actionButtonCallback = StartSkulkChallenge,
            },
            
            -- HIVE CHALLENGE
            MenuData.CreateChallengesMenuCategory
            {
                categoryName = "hiveChallenge",
                entryLabel = Locale.ResolveString("PLAY_HIVE_CHALLENGE"),
                texture = "ui/menu/training/hive_challenge_banner.dds",
                description = Locale.ResolveString("TUT_HIVE_CHALLENGE_TOOLTIP"),
                actionButtonText = Locale.ResolveString("PLAY"),
                actionButtonCallback = StartHiveChallenge,
            },
        },
    },
}