-- Build 344 baseline. Registered by lua/entry/CNBalanceReforge.entry, Priority 1, one step above
-- CNBalance.entry (Priority 0), so this layer lands after the vanilla 345 files and before the ns2.0
-- layer: 345 -> 344 baseline -> ns2.0 deltas. ModLoader keeps a single replace slot per target and the
-- last registration wins (core/lua/ModLoader.lua sorts the entries by Priority descending and then
-- loads them in that order), so the 2.0 bodies take precedence wherever both layers hook a file.

-- Foundation anchor. Balance/BalanceHealth/BalanceMisc and the kTechId sources (TechTreeConstants,
-- TechData, TechTree) stay on build 344 and are listed first; no layer below may replace them again.
ModLoader.SetupFileHook("lua/Balance.lua", "lua/CNBalance/344Reforge/Balance.lua", "replace")
ModLoader.SetupFileHook("lua/BalanceHealth.lua", "lua/CNBalance/344Reforge/BalanceHealth.lua", "replace")
ModLoader.SetupFileHook("lua/BalanceMisc.lua", "lua/CNBalance/344Reforge/BalanceMisc.lua", "replace")
ModLoader.SetupFileHook("lua/TechTreeConstants.lua", "lua/CNBalance/344Reforge/TechTreeConstants.lua", "replace")
ModLoader.SetupFileHook("lua/TechData.lua", "lua/CNBalance/344Reforge/TechData.lua", "replace")
ModLoader.SetupFileHook("lua/TechTree.lua", "lua/CNBalance/344Reforge/TechTree.lua", "replace")
ModLoader.SetupFileHook("lua/NetworkMessages.lua", "lua/CNBalance/344Reforge/NetworkMessages.lua", "replace")
ModLoader.SetupFileHook("lua/Alien.lua", "lua/CNBalance/344Reforge/Alien.lua", "replace")
ModLoader.SetupFileHook("lua/AlienUpgradeManager.lua", "lua/CNBalance/344Reforge/AlienUpgradeManager.lua", "replace")
ModLoader.SetupFileHook("lua/Gorge.lua", "lua/CNBalance/344Reforge/Gorge.lua", "replace")
ModLoader.SetupFileHook("lua/LOSMixin.lua", "lua/CNBalance/344Reforge/LOSMixin.lua", "replace")
ModLoader.SetupFileHook("lua/Observatory.lua", "lua/CNBalance/344Reforge/Observatory.lua", "replace")
ModLoader.SetupFileHook("lua/PhaseGate.lua", "lua/CNBalance/344Reforge/PhaseGate.lua", "replace")
ModLoader.SetupFileHook("lua/RoboticsFactory.lua", "lua/CNBalance/344Reforge/RoboticsFactory.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Weapon_Server.lua", "lua/CNBalance/344Reforge/Weapons/Weapon_Server.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Marine/Minigun.lua", "lua/CNBalance/344Reforge/Weapons/Marine/Minigun.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Marine/PulseGrenade.lua", "lua/CNBalance/344Reforge/Weapons/Marine/PulseGrenade.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Marine/Rifle.lua", "lua/CNBalance/344Reforge/Weapons/Marine/Rifle.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Alien/HydraAbility.lua", "lua/CNBalance/344Reforge/Weapons/Alien/HydraAbility.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Alien/BabblerEggAbility.lua", "lua/CNBalance/344Reforge/Weapons/Alien/BabblerEggAbility.lua", "replace")
ModLoader.SetupFileHook("lua/CommAbilities/Alien/EnzymeCloud.lua", "lua/CNBalance/344Reforge/CommAbilities/Alien/EnzymeCloud.lua", "replace")
ModLoader.SetupFileHook("lua/CommanderHelp.lua", "lua/CNBalance/344Reforge/CommanderHelp.lua", "replace")
ModLoader.SetupFileHook("lua/PrototypeLab_Server.lua", "lua/CNBalance/344Reforge/PrototypeLab_Server.lua", "replace")
ModLoader.SetupFileHook("lua/NanoShieldMixin.lua", "lua/CNBalance/344Reforge/NanoShieldMixin.lua", "replace")
ModLoader.SetupFileHook("lua/Armory_Server.lua", "lua/CNBalance/344Reforge/Armory_Server.lua", "replace")
ModLoader.SetupFileHook("lua/GUIExoEject.lua", "lua/CNBalance/344Reforge/GUIExoEject.lua", "replace")
ModLoader.SetupFileHook("lua/GUIClassicAmmo.lua", "lua/CNBalance/344Reforge/GUIClassicAmmo.lua", "replace")
ModLoader.SetupFileHook("lua/MarineOutlineMixin.lua", "lua/CNBalance/344Reforge/MarineOutlineMixin.lua", "replace")
ModLoader.SetupFileHook("lua/HiveVisionMixin.lua", "lua/CNBalance/344Reforge/HiveVisionMixin.lua", "replace")

ModLoader.SetupFileHook("lua/Shared.lua", "lua/CNBalance/344Reforge/Shared.lua", "replace")
ModLoader.SetupFileHook("lua/Globals.lua", "lua/CNBalance/344Reforge/Globals.lua", "replace")
ModLoader.SetupFileHook("lua/NS2Utility.lua", "lua/CNBalance/344Reforge/NS2Utility.lua", "replace")
ModLoader.SetupFileHook("lua/NS2Utility_Server.lua", "lua/CNBalance/344Reforge/NS2Utility_Server.lua", "replace")
ModLoader.SetupFileHook("lua/NS2Gamerules.lua", "lua/CNBalance/344Reforge/NS2Gamerules.lua", "replace")
ModLoader.SetupFileHook("lua/NetworkMessages_Server.lua", "lua/CNBalance/344Reforge/NetworkMessages_Server.lua", "replace")
ModLoader.SetupFileHook("lua/AmbientSound.lua", "lua/CNBalance/344Reforge/AmbientSound.lua", "replace")
ModLoader.SetupFileHook("lua/HitSounds.lua", "lua/CNBalance/344Reforge/HitSounds.lua", "replace")

ModLoader.SetupFileHook("lua/Player.lua", "lua/CNBalance/344Reforge/Player.lua", "replace")
ModLoader.SetupFileHook("lua/Player_Client.lua", "lua/CNBalance/344Reforge/Player_Client.lua", "replace")
ModLoader.SetupFileHook("lua/Player_Server.lua", "lua/CNBalance/344Reforge/Player_Server.lua", "replace")
ModLoader.SetupFileHook("lua/PlayingTeam.lua", "lua/CNBalance/344Reforge/PlayingTeam.lua", "replace")
ModLoader.SetupFileHook("lua/MarineTeam.lua", "lua/CNBalance/344Reforge/MarineTeam.lua", "replace")
ModLoader.SetupFileHook("lua/LiveMixin.lua", "lua/CNBalance/344Reforge/LiveMixin.lua", "replace")

ModLoader.SetupFileHook("lua/Marine.lua", "lua/CNBalance/344Reforge/Marine.lua", "replace")
ModLoader.SetupFileHook("lua/Marine_Server.lua", "lua/CNBalance/344Reforge/Marine_Server.lua", "replace")
ModLoader.SetupFileHook("lua/Exo.lua", "lua/CNBalance/344Reforge/Exo.lua", "replace")
ModLoader.SetupFileHook("lua/Exosuit.lua", "lua/CNBalance/344Reforge/Exosuit.lua", "replace")
ModLoader.SetupFileHook("lua/ExoVariantMixin.lua", "lua/CNBalance/344Reforge/ExoVariantMixin.lua", "replace")
-- JetpackOnBack is deliberately NOT pinned any more, reversed 2026-12-08 (P-27).  The 344 -> 345 delta is three
-- lines and one call: OnDestroy wraps StatsUI_RegisterLost(kTechId.Jetpack) in an if Server block, and the
-- 345-baseline ServerStats.lua this layer now ships provides that function.  CNBalance/JetpackOnBack.lua still
-- posts the client GetIsHighlightEnabled override on top of whichever body loads.

ModLoader.SetupFileHook("lua/Alien_Client.lua", "lua/CNBalance/344Reforge/Alien_Client.lua", "replace")
ModLoader.SetupFileHook("lua/Alien_Server.lua", "lua/CNBalance/344Reforge/Alien_Server.lua", "replace")
ModLoader.SetupFileHook("lua/Babbler.lua", "lua/CNBalance/344Reforge/Babbler.lua", "replace")
ModLoader.SetupFileHook("lua/BabblerClingMixin.lua", "lua/CNBalance/344Reforge/BabblerClingMixin.lua", "replace")
ModLoader.SetupFileHook("lua/BabblerOwnerMixin.lua", "lua/CNBalance/344Reforge/BabblerOwnerMixin.lua", "replace")
ModLoader.SetupFileHook("lua/Clog.lua", "lua/CNBalance/344Reforge/Clog.lua", "replace")
ModLoader.SetupFileHook("lua/Crag.lua", "lua/CNBalance/344Reforge/Crag.lua", "replace")
ModLoader.SetupFileHook("lua/Drifter.lua", "lua/CNBalance/344Reforge/Drifter.lua", "replace")
ModLoader.SetupFileHook("lua/Hydra.lua", "lua/CNBalance/344Reforge/Hydra.lua", "replace")

ModLoader.SetupFileHook("lua/ARC.lua", "lua/CNBalance/344Reforge/ARC.lua", "replace")
ModLoader.SetupFileHook("lua/ARC_Server.lua", "lua/CNBalance/344Reforge/ARC_Server.lua", "replace")
ModLoader.SetupFileHook("lua/Cyst.lua", "lua/CNBalance/344Reforge/Cyst.lua", "replace")
ModLoader.SetupFileHook("lua/Cyst_Server.lua", "lua/CNBalance/344Reforge/Cyst_Server.lua", "replace")
ModLoader.SetupFileHook("lua/InfantryPortal.lua", "lua/CNBalance/344Reforge/InfantryPortal.lua", "replace")
ModLoader.SetupFileHook("lua/CommAbilities/Alien/HallucinationCloud.lua", "lua/CNBalance/344Reforge/CommAbilities/Alien/HallucinationCloud.lua", "replace")
ModLoader.SetupFileHook("lua/CommAbilities/Alien/ShadeInk.lua", "lua/CNBalance/344Reforge/CommAbilities/Alien/ShadeInk.lua", "replace")

ModLoader.SetupFileHook("lua/GUIExoThruster.lua", "lua/CNBalance/344Reforge/GUIExoThruster.lua", "replace")
ModLoader.SetupFileHook("lua/GUIFirstPersonSpectate.lua", "lua/CNBalance/344Reforge/GUIFirstPersonSpectate.lua", "replace")
ModLoader.SetupFileHook("lua/GUIInsight_Graphs.lua", "lua/CNBalance/344Reforge/GUIInsight_Graphs.lua", "replace")
ModLoader.SetupFileHook("lua/GUIRailgun.lua", "lua/CNBalance/344Reforge/GUIRailgun.lua", "replace")
ModLoader.SetupFileHook("lua/Hive_Client.lua", "lua/CNBalance/344Reforge/Hive_Client.lua", "replace")
ModLoader.SetupFileHook("lua/Hud/GUINotificationItem.lua", "lua/CNBalance/344Reforge/Hud/GUINotificationItem.lua", "replace")
ModLoader.SetupFileHook("lua/Hud/HelpScreen/HelpScreenContent.lua", "lua/CNBalance/344Reforge/Hud/HelpScreen/HelpScreenContent.lua", "replace")
ModLoader.SetupFileHook("lua/Hud/Marine/GUIExoHUD.lua", "lua/CNBalance/344Reforge/Hud/Marine/GUIExoHUD.lua", "replace")
ModLoader.SetupFileHook("lua/Hud/Marine/GUIMarineHUD.lua", "lua/CNBalance/344Reforge/Hud/Marine/GUIMarineHUD.lua", "replace")

ModLoader.SetupFileHook("lua/Insight.lua", "lua/CNBalance/344Reforge/Insight.lua", "replace")
ModLoader.SetupFileHook("lua/Location.lua", "lua/CNBalance/344Reforge/Location.lua", "replace")
ModLoader.SetupFileHook("lua/MinimapMappableMixin.lua", "lua/CNBalance/344Reforge/MinimapMappableMixin.lua", "replace")
ModLoader.SetupFileHook("lua/PropDynamic.lua", "lua/CNBalance/344Reforge/PropDynamic.lua", "replace")
ModLoader.SetupFileHook("lua/VoiceOver.lua", "lua/CNBalance/344Reforge/VoiceOver.lua", "replace")
-- MedPack is deliberately NOT pinned any more, reversed 2026-12-08 (P-27).  Four added lines inside OnTouch call
-- StatsUI_RegisterTSS("MarineMedsReceived", recipient:GetSteamId(), 1) behind a GetSteamId/Player guard;
-- CNBalance/MedPack.lua posts a complete OnTouch override on top, so the 345 body's copy is superseded anyway,
-- and the ns2.0 regen constants it reads come from BalanceHealth.lua, not from the pinned body.

-- ParasiteMixin is deliberately NOT pinned any more, reversed 2026-12-08 (P-27).  Six added lines, two calls:
-- StatsUI_RegisterTSS("Parasite", fromPlayer:GetSteamId(), 1) for skulks landing on players and on
-- Mine/ARC/PhaseGate.  Both resolve against the shipped ServerStats.lua.  Nothing posts onto this target.
ModLoader.SetupFileHook("lua/PathingMixin.lua", "lua/CNBalance/344Reforge/PathingMixin.lua", "replace")
ModLoader.SetupFileHook("lua/PrototypeLab.lua", "lua/CNBalance/344Reforge/PrototypeLab.lua", "replace")
ModLoader.SetupFileHook("lua/SentryBattery.lua", "lua/CNBalance/344Reforge/SentryBattery.lua", "replace")
ModLoader.SetupFileHook("lua/ServerAdminCommands.lua", "lua/CNBalance/344Reforge/ServerAdminCommands.lua", "replace")
ModLoader.SetupFileHook("lua/Shade.lua", "lua/CNBalance/344Reforge/Shade.lua", "replace")
ModLoader.SetupFileHook("lua/Shell.lua", "lua/CNBalance/344Reforge/Shell.lua", "replace")
ModLoader.SetupFileHook("lua/Shift.lua", "lua/CNBalance/344Reforge/Shift.lua", "replace")
ModLoader.SetupFileHook("lua/SleeperMixin.lua", "lua/CNBalance/344Reforge/SleeperMixin.lua", "replace")
ModLoader.SetupFileHook("lua/Spur.lua", "lua/CNBalance/344Reforge/Spur.lua", "replace")
ModLoader.SetupFileHook("lua/TechTree_Server.lua", "lua/CNBalance/344Reforge/TechTree_Server.lua", "replace")
ModLoader.SetupFileHook("lua/Tunnel.lua", "lua/CNBalance/344Reforge/Tunnel.lua", "replace")
ModLoader.SetupFileHook("lua/UmbraMixin.lua", "lua/CNBalance/344Reforge/UmbraMixin.lua", "replace")
ModLoader.SetupFileHook("lua/Veil.lua", "lua/CNBalance/344Reforge/Veil.lua", "replace")
ModLoader.SetupFileHook("lua/WeaponOwnerMixin.lua", "lua/CNBalance/344Reforge/WeaponOwnerMixin.lua", "replace")

ModLoader.SetupFileHook("lua/Weapons/Alien/Ability.lua", "lua/CNBalance/344Reforge/Weapons/Alien/Ability.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Alien/BabblerAbility.lua", "lua/CNBalance/344Reforge/Weapons/Alien/BabblerAbility.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Alien/Gore.lua", "lua/CNBalance/344Reforge/Weapons/Alien/Gore.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Alien/Spit.lua", "lua/CNBalance/344Reforge/Weapons/Alien/Spit.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Alien/StompMixin.lua", "lua/CNBalance/344Reforge/Weapons/Alien/StompMixin.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Alien/Web.lua", "lua/CNBalance/344Reforge/Weapons/Alien/Web.lua", "replace")

ModLoader.SetupFileHook("lua/Weapons/Marine/Axe.lua", "lua/CNBalance/344Reforge/Weapons/Marine/Axe.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Marine/Claw.lua", "lua/CNBalance/344Reforge/Weapons/Marine/Claw.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Marine/ClipWeapon.lua", "lua/CNBalance/344Reforge/Weapons/Marine/ClipWeapon.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Marine/ExoWeaponHolder.lua", "lua/CNBalance/344Reforge/Weapons/Marine/ExoWeaponHolder.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Marine/ExoWeaponSlotMixin.lua", "lua/CNBalance/344Reforge/Weapons/Marine/ExoWeaponSlotMixin.lua", "replace")
-- Weapons/Marine/GasGrenade is deliberately NOT pinned any more, reversed 2026-12-08 (P-27).  Five added lines:
-- GasGrenade:OnDestroy calls StatsUI_RegisterLost(kTechId.GasGrenade) and then PredictedProjectile.OnDestroy(self),
-- which the still pinned Weapons/PredictedProjectile.lua:553 answers.  CNBalance/Weapons/Marine/GasGrenade.lua
-- posts the NerveGasCloud OnCreate/DoNerveGasDamage overrides on top and is untouched by the change.
ModLoader.SetupFileHook("lua/Weapons/Marine/LayMines.lua", "lua/CNBalance/344Reforge/Weapons/Marine/LayMines.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Marine/Shotgun.lua", "lua/CNBalance/344Reforge/Weapons/Marine/Shotgun.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Marine/Welder.lua", "lua/CNBalance/344Reforge/Weapons/Marine/Welder.lua", "replace")

ModLoader.SetupFileHook("lua/Weapons/ViewModel.lua", "lua/CNBalance/344Reforge/Weapons/ViewModel.lua", "replace")
ModLoader.SetupFileHook("lua/Whip.lua", "lua/CNBalance/344Reforge/Whip.lua", "replace")
ModLoader.SetupFileHook("lua/Whip_Server.lua", "lua/CNBalance/344Reforge/Whip_Server.lua", "replace")
ModLoader.SetupFileHook("lua/bots/MinigunBrain.lua", "lua/CNBalance/344Reforge/bots/MinigunBrain.lua", "replace")
ModLoader.SetupFileHook("lua/bots/RailgunBrain.lua", "lua/CNBalance/344Reforge/bots/RailgunBrain.lua", "replace")

-- Rest of the bot layer. The files under lua/bots/ that we ship a delta for are already 344-based, but the
-- ones we never touched fell through to 345, and the two baselines do not share a symbol set: build 345
-- added 108 functions (BotPathing_*, GetBotLocationHint, GetBotMapBlipType...) that 344 never had, so a
-- 345 bot file running on 344 BotUtils calls straight into nil, and a 344-based file of ours indexes 345
-- globals that only exist when 345 BotUtils survives its own load. Pinning the directory to 344 keeps the
-- bot layer self-contained. Bishop posts onto these files and uses none of the 345-only symbols; it also
-- replaced BotMotion.lua too, which loses the single replace slot to this pin: its move-side deltas were
-- merged into bots/BotMotion.lua, the hook was dropped from lua/bishop/FileHooks.lua and the fork was deleted
-- there, so the slot cannot be re-pointed at a file that no longer exists. BrainSenses.lua is bishop's, this
-- layer never hooks it. 20 further bot files are byte-identical in both builds (DebugGUI/,
-- Bot.lua, the *_Brain
-- shells for fade/gorge/lerk/onos/skulk, TestBot, UnitTests...) and are deliberately left alone - a
-- replace hook for those would only add loading work without changing anything.
--
-- BotTeamController is the one deliberate exception: no hook, so the original build 345 file loads. It
-- gives nothing up by that - all 13 methods of the 344 body are still there, and every call it makes
-- outside itself resolves against the pinned layer: OnConsoleAddBots/OnConsoleRemoveBots with the "com"
-- botType that build 344 already maps onto CommanderBot, gServerBots, gCommanderBots, GetTeam, and
-- Entity:AddTimedCallback, Entity.lua being unpinned. What it changes is only how the fill gets delivered
-- - a step limit, an action interval, an update lock against the PostJoinTeam re-entry that the 344 body
-- complains about in its own comment, and a drain of the leftovers in place of a bulk remove. Bishop's
-- manager forwards to it while its manage switch is off, which is the shipped default.
ModLoader.SetupFileHook("lua/bots/AlienTeamBrain.lua", "lua/CNBalance/344Reforge/bots/AlienTeamBrain.lua", "replace")
ModLoader.SetupFileHook("lua/bots/BotAccuracyTracker.lua", "lua/CNBalance/344Reforge/bots/BotAccuracyTracker.lua", "replace")
ModLoader.SetupFileHook("lua/bots/BotDebug.lua", "lua/CNBalance/344Reforge/bots/BotDebug.lua", "replace")
ModLoader.SetupFileHook("lua/bots/BotDebuggingManager.lua", "lua/CNBalance/344Reforge/bots/BotDebuggingManager.lua", "replace")
ModLoader.SetupFileHook("lua/bots/BotDebuggingNetworkMessages_Server.lua", "lua/CNBalance/344Reforge/bots/BotDebuggingNetworkMessages_Server.lua", "replace")
ModLoader.SetupFileHook("lua/bots/BotMotion.lua", "lua/CNBalance/344Reforge/bots/BotMotion.lua", "replace")
ModLoader.SetupFileHook("lua/bots/BotUtils.lua", "lua/CNBalance/344Reforge/bots/BotUtils.lua", "replace")
ModLoader.SetupFileHook("lua/bots/Bot_Server.lua", "lua/CNBalance/344Reforge/bots/Bot_Server.lua", "replace")
ModLoader.SetupFileHook("lua/bots/CommanderBrain.lua", "lua/CNBalance/344Reforge/bots/CommanderBrain.lua", "replace")
ModLoader.SetupFileHook("lua/bots/CommonActions.lua", "lua/CNBalance/344Reforge/bots/CommonActions.lua", "replace")
ModLoader.SetupFileHook("lua/bots/CommonAlienActions.lua", "lua/CNBalance/344Reforge/bots/CommonAlienActions.lua", "replace")
ModLoader.SetupFileHook("lua/bots/CommonMarineActions.lua", "lua/CNBalance/344Reforge/bots/CommonMarineActions.lua", "replace")
ModLoader.SetupFileHook("lua/bots/LocationContention.lua", "lua/CNBalance/344Reforge/bots/LocationContention.lua", "replace")
ModLoader.SetupFileHook("lua/bots/LocationGraph.lua", "lua/CNBalance/344Reforge/bots/LocationGraph.lua", "replace")
ModLoader.SetupFileHook("lua/bots/ManyToOne.lua", "lua/CNBalance/344Reforge/bots/ManyToOne.lua", "replace")
ModLoader.SetupFileHook("lua/bots/MarineBrain.lua", "lua/CNBalance/344Reforge/bots/MarineBrain.lua", "replace")
ModLoader.SetupFileHook("lua/bots/MarineTeamBrain.lua", "lua/CNBalance/344Reforge/bots/MarineTeamBrain.lua", "replace")
ModLoader.SetupFileHook("lua/bots/PlayerBrain.lua", "lua/CNBalance/344Reforge/bots/PlayerBrain.lua", "replace")

ModLoader.SetupFileHook("lua/TechTreeButtons.lua", "lua/CNBalance/344Reforge/TechTreeButtons.lua", "replace")
ModLoader.SetupFileHook("lua/Commander_Buttons.lua", "lua/CNBalance/344Reforge/Commander_Buttons.lua", "replace")
ModLoader.SetupFileHook("lua/GUICommanderButtons.lua", "lua/CNBalance/344Reforge/GUICommanderButtons.lua", "replace")
ModLoader.SetupFileHook("lua/GUICommanderTooltip.lua", "lua/CNBalance/344Reforge/GUICommanderTooltip.lua", "replace")
ModLoader.SetupFileHook("lua/Commander_Client.lua", "lua/CNBalance/344Reforge/Commander_Client.lua", "replace")
ModLoader.SetupFileHook("lua/NetworkMessages_Client.lua", "lua/CNBalance/344Reforge/NetworkMessages_Client.lua", "replace")
ModLoader.SetupFileHook("lua/BuildUtility.lua", "lua/CNBalance/344Reforge/BuildUtility.lua", "replace")
ModLoader.SetupFileHook("lua/MarineTechMap.lua", "lua/CNBalance/344Reforge/MarineTechMap.lua", "replace")
ModLoader.SetupFileHook("lua/AlienTechMap.lua", "lua/CNBalance/344Reforge/AlienTechMap.lua", "replace")
ModLoader.SetupFileHook("lua/AlienCommander.lua", "lua/CNBalance/344Reforge/AlienCommander.lua", "replace")
ModLoader.SetupFileHook("lua/ResearchMixin.lua", "lua/CNBalance/344Reforge/ResearchMixin.lua", "replace")
ModLoader.SetupFileHook("lua/Hud/GUIEvent.lua", "lua/CNBalance/344Reforge/Hud/GUIEvent.lua", "replace")
ModLoader.SetupFileHook("lua/Armory.lua", "lua/CNBalance/344Reforge/Armory.lua", "replace")
ModLoader.SetupFileHook("lua/Marine_Client.lua", "lua/CNBalance/344Reforge/Marine_Client.lua", "replace")
ModLoader.SetupFileHook("lua/GUISensorBlips.lua", "lua/CNBalance/344Reforge/GUISensorBlips.lua", "replace")

ModLoader.SetupFileHook("lua/Weapons/Alien/SpitSpray.lua", "lua/CNBalance/344Reforge/Weapons/Alien/SpitSpray.lua", "replace")
ModLoader.SetupFileHook("lua/DamageMixin.lua", "lua/CNBalance/344Reforge/DamageMixin.lua", "replace")
ModLoader.SetupFileHook("lua/DisorientableMixin.lua", "lua/CNBalance/344Reforge/DisorientableMixin.lua", "replace")
ModLoader.SetupFileHook("lua/Weapons/Alien/Shockwave.lua", "lua/CNBalance/344Reforge/Weapons/Alien/Shockwave.lua", "replace")
ModLoader.SetupFileHook("lua/CommAbilities/Alien/BoneWall.lua", "lua/CNBalance/344Reforge/CommAbilities/Alien/BoneWall.lua", "replace")
ModLoader.SetupFileHook("lua/CommAbilities/Alien/MucousMembrane.lua", "lua/CNBalance/344Reforge/CommAbilities/Alien/MucousMembrane.lua", "replace")
ModLoader.SetupFileHook("lua/MarineCommander_Server.lua", "lua/CNBalance/344Reforge/MarineCommander_Server.lua", "replace")
ModLoader.SetupFileHook("lua/PowerPoint.lua", "lua/CNBalance/344Reforge/PowerPoint.lua", "replace")
ModLoader.SetupFileHook("lua/WhipBomb.lua", "lua/CNBalance/344Reforge/WhipBomb.lua", "replace")
ModLoader.SetupFileHook("lua/Hydra_Server.lua", "lua/CNBalance/344Reforge/Hydra_Server.lua", "replace")

ModLoader.SetupFileHook("lua/Skulk.lua", "lua/CNBalance/344Reforge/Skulk.lua", "replace")
ModLoader.SetupFileHook("lua/Lerk.lua", "lua/CNBalance/344Reforge/Lerk.lua", "replace")
ModLoader.SetupFileHook("lua/Onos.lua", "lua/CNBalance/344Reforge/Onos.lua", "replace")
ModLoader.SetupFileHook("lua/Fade.lua", "lua/CNBalance/344Reforge/Fade.lua", "replace")
ModLoader.SetupFileHook("lua/JetpackMarine.lua", "lua/CNBalance/344Reforge/JetpackMarine.lua", "replace")
ModLoader.SetupFileHook("lua/SprintMixin.lua", "lua/CNBalance/344Reforge/SprintMixin.lua", "replace")
-- Ground movement is deliberately NOT pinned any more, reversed 2026-12-09.  The target resolves to
-- core/lua/Mixins/GroundMoveMixin.lua (nothing under ns2/lua carries that path).  The 344 body has no method the 345
-- one lacks - 17 functions against 18, the extra being GetShouldDoStepOverCheck, which nothing outside the file
-- calls - so grafting "what 344 needs" onto the 345 body came out empty and the result was byte-identical to the
-- shipped file: the same no-op replace that Commander_GhostStructure was.  The one 345-only entry point the body
-- reaches for, GetViewCoordsZAxis, is defined by ScriptActor.lua:282, which has never been pinned; the 344 body's
-- equivalent is self:GetViewCoords().zAxis at its line 264.  The remaining names it calls are entity level and come
-- from the unpinned world either way.
-- ControllerMixin below stays pinned on purpose: it owns GetPlayerCollisionsIgnored and SetIgnorePlayerCollisions,
-- which build 345 dropped and both are read inside that file, and the one method 345 added there, SetPositions, has
-- zero callers outside core/lua/Mixins/ControllerMixin.lua itself across ns2/lua, both mod repos and the shipped
-- binaries, so keeping the 344 body costs nothing.
ModLoader.SetupFileHook("lua/Mixins/ControllerMixin.lua", "lua/CNBalance/344Reforge/Mixins/ControllerMixin.lua", "replace")
ModLoader.SetupFileHook("lua/WallMovementMixin.lua", "lua/CNBalance/344Reforge/WallMovementMixin.lua", "replace")

-- Hallucination brain wiring.  The 344 and 345 bodies of this file are identical, so pinning costs nothing, and
-- it is the only way to reach the brain:SetSenses wiring that used to sit in a post hook - the post hook called
-- SetTeamNumber/SetParentSenses unconditionally and both methods exist solely on bishop's BrainSenses, so a
-- hallucination threw on its first update whenever bishop was absent.  The merged body keeps the wiring behind
-- existence tests and also absorbs the SendTeamMessage stub the post hook used to add.
ModLoader.SetupFileHook("lua/PlayerHallucinationMixin.lua", "lua/CNBalance/344Reforge/PlayerHallucinationMixin.lua", "replace")

-- Options menu.  The 345-only gameplay switches are pruned out of the General tab and re-listed on the advanced
-- page under our own categories, so the option paths survive a later unpin.  AdvancedMenuData is byte-identical
-- in both builds; MenuData stays on the 345 body because the graphics and sound tabs must keep their additions.
ModLoader.SetupFileHook("lua/menu2/MenuData.lua", "lua/CNBalance/344Reforge/menu2/MenuData.lua", "replace")
ModLoader.SetupFileHook("lua/AdvancedOptions.lua", "lua/CNBalance/344Reforge/AdvancedOptions.lua", "post")
ModLoader.SetupFileHook("lua/menu2/AdvancedMenuData.lua", "lua/CNBalance/344Reforge/menu2/AdvancedMenuData.lua", "replace")

-- Fog of war.  Build 344 has no fog at all (MapBlip is 527 lines and never mentions a fog ghost), so these two
-- targets cannot be pinned and still offer the feature.  They run on a copy of the 345 body instead, the only
-- two files in this directory that are not a byte-for-byte 344 body.  The copies had the community-mod content
-- taken out: the whole blip override chain in MapBlipMixin:GetMapBlipInfo, and the six kMinimapBlipType keys
-- in MapBlip that only exist in the 345 enum - globals stay on 344, so those would be nil table indices.
-- FogOfWarEntity.lua is loaded straight from the game files; it needs nothing the 344 baseline lacks, and its
-- player blip lifetime is overridden from the top of MapBlipMixin.lua, the only place that loads it.
ModLoader.SetupFileHook("lua/MapBlipMixin.lua", "lua/CNBalance/344Reforge/MapBlipMixin.lua", "replace")
ModLoader.SetupFileHook("lua/MapBlip.lua", "lua/CNBalance/344Reforge/MapBlip.lua", "replace")

-- Improved structure placing was hooked to a copy of the build 345 body until 2026-12-09.  The copy turned out to
-- be byte-identical to the shipped file, so the replace hook did nothing but occupy the slot - isp_* still works,
-- it just comes straight from the game now.  Build 344 has none of it, so this target must never be pinned.

-- Digest duration, merged from the CNHumanTweaks layer of the [CN] Community Booting mod (it was Priority 400).
-- DigestMixin.lua is byte-identical in 344 and 345, so pinning it costs nothing and keeps the 0.35 out of a
-- second file: the duration is a file local, unreachable from a post hook.  It is the value clogs use - build
-- 345 hands Clog a GetDigestDuration of its own, which is community-mod code that shipped inside the official
-- file; the 344 Clog we pin has none and falls back to this default.  Hydras keep kHydraDigestDuration = 1.
ModLoader.SetupFileHook("lua/DigestMixin.lua", "lua/CNBalance/344Reforge/DigestMixin.lua", "replace")

-- Idle physics skipping is deliberately NOT pinned any more, reversed 2026-12-07 (P-26).  Door, CommandStructure,
-- ResourcePoint and ResourceTower only gained a GetCanSkipPhysics method in build 345: every trimmed line of the
-- four 344 bodies is present in the 345 ones (0 lines removed, networkVars identical 4/4, 14/14, 5/5, 14/14), so
-- no live file can be missing an entry point.  The single caller, core/lua/Mixins/BaseModelMixin.lua:1348, tests
-- self.GetCanSkipPhysics before calling it, GetCanSkipIdlePhysics lives in the unpinned ScriptActor_Server.lua:201,
-- and the 47 shipped exe/dll never mention the symbol.  ResourceTower was judged separately: build 344 loads
-- SleeperMixin and answers GetCanSleep with false, so the tower sat in the sleeper set it could never sleep, while
-- build 345 leaves the mixin out.  Nothing reads a tower's sleep state - in the whole 345 tree the sleeper API is
-- called only from per-class GetCanSleep definitions, from the still pinned 344Reforge/SleeperMixin.lua and from the
-- existence-guarded TeleportMixin.lua:86 - and both ResourceTower_Server bodies are sleep free (89 vs 91 lines,
-- zero hits), so its pinned twin keeps working.  The eight remaining classes of the family (InfantryPortal,
-- Observatory, PhaseGate, PropDynamic, PrototypeLab, RoboticsFactory, Tunnel, Weapons/ViewModel) stay pinned:
-- their deltas run 11-58 lines and mix real 344 differences in.

-- Bot pathing obstacles are deliberately NOT pinned, reversed 2026-12-07.  The 344 body asks the engine for a
-- full-height column (local height = 1000.0 into Pathing.AddObstacle) and build 345 rejects that outright:
-- log.old.txt carries 776 "ServerUpdate : Error: Rejected obstacle with radius ..., height 1000.000000" lines
-- over 17 different radii, so every structure obstacle was dropped on the floor and nothing blocked bot pathing
-- at all.  The 345 body measures the span from the mesh floor (GetObstacleSpan) and tags it with the team poly
-- areas that 344Reforge/bots/BotUtils.lua:367-369 and :478 already filter on, which is the behaviour this layer
-- wants.  Nothing outside the file needs the removed members and Bishop only post-wraps AddToMesh.

-- Damage-direction indicator.  Build 345 moved the AddTakeDamageIndicator call out of CombatMixin:OnCombatUpdate
-- and into Player:UpdateDamageIndicators in Player_Client.  Player_Client is a pinned 344 body, whose version of
-- that function only expires old entries and never calls it, so with the 345 CombatMixin nothing in the shipped
-- build fed the list at all and GUIDamageIndicators was reading an always-empty table.  Two changed functions and
-- nothing added, so no live file can be missing an entry point here; the other difference is 345's extra team-index
-- guard in OnTakeDamage, which the pinned 344 GetTeamBrain path already tolerated.
ModLoader.SetupFileHook("lua/CombatMixin.lua", "lua/CNBalance/344Reforge/CombatMixin.lua", "replace")

-- Skulk stab focus bonus.  Build 345 deleted StabBlink:GetIsAffectedByFocus and StabBlink:GetMaxFocusBonusDamage.
-- The focus branch in DamageTypes is gated on doer.GetIsAffectedByFocus, so dropping the methods takes the stab out
-- of the bonus silently instead of failing.  The 344 body restores it through kStabFocusDamageBonusAtMax, which
-- 344Reforge/BalanceMisc.lua still defines; OnTag itself differs only in its PROFILE label.
ModLoader.SetupFileHook("lua/Weapons/Alien/StabBlink.lua", "lua/CNBalance/344Reforge/Weapons/Alien/StabBlink.lua", "replace")

-- Gorge spikes.  Build 345 passes doBoxTrace = true into GetBulletTargets, so every spike tests the full kSpikeSize
-- box rather than the ray it was tuned against.  That is a hit-volume change, not a fix.
ModLoader.SetupFileHook("lua/Weapons/Alien/SpikesMixin.lua", "lua/CNBalance/344Reforge/Weapons/Alien/SpikesMixin.lua", "replace")

-- Ammo pack refill.  Build 345 hands out math.max(AmmoPack.kNumClips, child:GetMaxClips()) clips, which tops a
-- marine up to full on every pack instead of paying out the flat 344 amount.  Nothing in CNBalance/AmmoPack.lua
-- touches OnTouch, so the post hook there and this pin are independent.
ModLoader.SetupFileHook("lua/AmmoPack.lua", "lua/CNBalance/344Reforge/AmmoPack.lua", "replace")

-- Kill and construction points.  Build 345 rescales OnConstructionComplete to kTechDataBuildTime (buildtime/5 for
-- aliens, buildtime/2 for marines) instead of the flat kBuildPointValue, hard-codes Hydra out of construction
-- points, and reads the gestation tech id in GetPointValue so an embryo is worth whatever it was about to become.
-- All three are economy changes.  Mixin/PointGiverMixin.lua still works on the 344 body: it only needs the
-- kNoConstructPoints upvalue (line 78 in both builds, and it already lists Hydra) and PreOnKill, which the 344 file
-- also defines and LiveMixin calls.
ModLoader.SetupFileHook("lua/PointGiverMixin.lua", "lua/CNBalance/344Reforge/PointGiverMixin.lua", "replace")

-- Exo refit use-hint.  Armory, Armory_Server, MarineTeam and GUIMarineBuyMenu all run 344-shaped bodies with no
-- refit path, but the 345 MarineActionFinderMixin still prints an EXO_REFIT hint whenever an exo sits on an armory.
-- One changed function, two lines, and nothing outside this file reads them.
ModLoader.SetupFileHook("lua/MarineActionFinderMixin.lua", "lua/CNBalance/344Reforge/MarineActionFinderMixin.lua", "replace")

-- Gameplay-number audit batch, 2026-12-05: the G1 group of the pin checklist (README section 12.5b).  Six files
-- that still loaded their build 345 body.  A line by line diff against build 344 found no gameplay number in any
-- of them - the deltas are guards, loop shapes and refactorings - but all six belong to the baseline this layer
-- exists to restore, so they are pinned anyway.  Both gates pass: no call in the six 344 bodies points at a
-- function build 345 removed, and the only function build 345 added among them, BulletsMixin:ApplyBulletStats,
-- is called from Weapons/Marine/Shotgun.lua:392 alone - a file this layer already replaces, so it is dead code
-- either way.
-- ScoringMixin: build 344 asserts inside SetCommanderExitTime; bishop/fixes/ScoringMixin.lua posts on top of this
-- file and redefines that function nil-safely, so the assert never runs.  PlayerRanking_Server.lua stays unpinned
-- and keeps calling SetCommanderEntranceTime for nominees, which the 344 body now answers per chair stint instead
-- of per round.  OnCommanderStructureLogout comes back and CommandStructure_Server.lua:364 only calls it behind a
-- presence test, so both baselines are safe there.
ModLoader.SetupFileHook("lua/ScoringMixin.lua", "lua/CNBalance/344Reforge/ScoringMixin.lua", "replace")
-- ResourceTower: 89 -> 91 lines and no numeric line differs; our Structures/ResourceTower_Server.lua post still
-- replaces OnUpdate on top of this body.
ModLoader.SetupFileHook("lua/ResourceTower_Server.lua", "lua/CNBalance/344Reforge/ResourceTower_Server.lua", "replace")
-- Corrode: build 345 only caches Shared.GetTime() and adds a HasMixin(self, "MobileTarget") guard on the tunnel
-- branch.  No corrosion number changes and nothing posts onto this file.
ModLoader.SetupFileHook("lua/CorrodeMixin.lua", "lua/CNBalance/344Reforge/CorrodeMixin.lua", "replace")
-- DropPack: the 345 body dropped the lastOnGroundUpdate throttle and the fallSpeed reset that our own
-- CNBalance/DropPack.lua post re-implements, so pinning 344 just puts the surrounding code back in the shape
-- that post already expects.
ModLoader.SetupFileHook("lua/DropPack.lua", "lua/CNBalance/344Reforge/DropPack.lua", "replace")
-- Spores: 212 -> 207 lines, zero numeric lines differ, the same fifteen functions on both sides.
ModLoader.SetupFileHook("lua/Weapons/Alien/Spores.lua", "lua/CNBalance/344Reforge/Weapons/Alien/Spores.lua", "replace")
-- BulletsMixin: keeps ApplyBulletGameplayEffects, which Mixin/BulletsMixin.lua wraps, and loses only the
-- shotgun-only ApplyBulletStats described above.
ModLoader.SetupFileHook("lua/Weapons/BulletsMixin.lua", "lua/CNBalance/344Reforge/Weapons/BulletsMixin.lua", "replace")
