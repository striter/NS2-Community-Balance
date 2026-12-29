kRelevancyRangeCap = 41
kMatchMinPlayers = 10

--Resources system starts here
kShowDeathStatus = true
kPlayingTeamInitialTeamRes = 60   --60
kMarineInitialIndivRes = 15
kAlienInitialIndivRes = 12
kResourceTowerResourceInterval = 6
kTeamResourceWithoutTower = 0.5
kEfficiencyTable = {1, 1, 0.8, 0.5,0.35}
kResCatchUpPerRT = 0.25 kResCatchUpMax = 1.0
kTeamResourceEachTower = 1
kPlayerResEachTower = 0.125 kPlayerResDeductionAboveLimit = 0 --0.0025
kSecondInitialInfantryPortalMinPlayerCount = 8

--Pres reward for aggressive playing (too many farmers?)
kTechDataPersonalResOnKill = {
    --Marines
    [kTechId.PowerPoint] = 1,
    [kTechId.MAC] = 0.3,    [kTechId.SentryBattery] = 2, [kTechId.Sentry] = 0.5, [kTechId.ARC] = 1,      --CPVE
    --[kTechId.Extractor] = 2, [kTechId.PoweredExtractor] = 2,
    --[kTechId.RoboticsFactory] = 2, [kTechId.ARCRoboticsFactory] = 2,
    --[kTechId.CommandStation] = 12, [kTechId.StandardStation] = 15, [kTechId.ExplosiveStation] = 15, [kTechId.ArmorStation] = 15, [ kTechId.ElectronicStation ] = 15,
    [kTechId.Mine] = 0.3,    [kTechId.MarineSentry] = 1,   --PPVE
    --[kTechId.InfantryPortal] = 2,
    
    [kTechId.Shotgun] = 1.5, [kTechId.HeavyMachineGun] = 1.5, [kTechId.GrenadeLauncher] = 1.5, [kTechId.Flamethrower] = 1.5, [kTechId.Cannon] = 1.5,    --Special one for gorgie
    [kTechId.Welder] = 0.1, [kTechId.CombatBuilder] = 0.2,
    
    --Aliens
    [kTechId.Spores] = 0.1,
    [kTechId.Egg] = 0.2,[kTechId.Cyst] = 0.2, [kTechId.Drifter] = 0.3,    --[kTechId.DrifterEgg] = 0.5,
    --[kTechId.Hydra] = 0.1,[kTechId.SporeMine] = 0.1,[kTechId.BabblerEgg] = 1,       --PPVE
    --[kTechId.Shell] = 2.5, [kTechId.Veil] = 2.5, [kTechId.Spur] = 2.5,
    --[kTechId.Whip] = 1.5, [kTechId.Shift] = 2, [kTechId.Crag] = 2, [kTechId.Shade] = 2,       --CPVE
    --[kTechId.Harvester] = 2, [kTechId.Tunnel] = 3, [kTechId.InfestedTunnel] = 3, [kTechId.GorgeTunnel] = 3,
    --[kTechId.Hive] = 6, [kTechId.ShiftHive] = 6, [kTechId.CragHive] = 6, [kTechId.ShadeHive] = 6,
}

--TRes reward to kill certain structures, snowball rolling
kTechDataTeamResOnKill = {
    --Marines
    [kTechId.CommandStation] = 12, [kTechId.StandardStation] = 15, [kTechId.ExplosiveStation] = 15, [kTechId.ArmorStation] = 15, [kTechId.ElectronicStation] = 15,
    
    --Aliens
    [kTechId.Hive] = 8, [kTechId.ShiftHive] = 10, [kTechId.CragHive] = 10, [kTechId.ShadeHive] = 10,
}

--If a player kills too many players and crushing the game 
kAssistMinimumDamageFraction = 0.35      --Avoid parasiter or babbler assists ,feels pretty weird
kBountyScoreEachKill = 2 kBountyScoreGroupKill = 1 kMaxBountyScore = 512       --You can't kill 256 players in a row?
kBountyClaimMinMarine = 3 kBountyClaimMinJetpack = 5 kBountyClaimMinExo = 6
kBountyClaimMinSkulk = 3 kBountyClaimMinAlien = 5 kBountyClaimMinFade = 6 kBountyClaimMinOnos = 7
kBountyCooldown = 20 kBountyClaimMultiplier = 2
kBountyTeammateRadius = 30 kBountyMinTeammatesNearby = 1  --Don't stack bounty when teammates are nearby (team effort, not solo carry)

--Toy for marine commander (remove all marines passive income)
kMilitaryProtocolResearchCost = 0
kMilitaryProtocolResearchTime = 12
kMilitaryProtocolResearchDurationPerExtraPlayer = 0.05
kMilitaryProtocolTeamResourcesPerKill = {          --Append kTechDataTeamResOnKill above
    [kTechId.Drifter] = 1,
    [kTechId.Harvester] = 2, [kTechId.Tunnel] = 2, [kTechId.InfestedTunnel] = 2, [kTechId.GorgeTunnel] = 2,
    [kTechId.Whip] = 2, [kTechId.Shift] = 2, [kTechId.Crag] = 2, [kTechId.Shade] = 2,
    [kTechId.Skulk] = 2, [kTechId.Gorge] = 2,[kTechId.Prowler] = 3, [kTechId.Lerk] = 3, [kTechId.Fade] = 5, [kTechId.Vokex] = 5,[kTechId.Onos] = 8,
    [kTechId.Shell] = 2, [kTechId.Veil] = 2, [kTechId.Spur] = 2,
    [kTechId.Hive] = 8, [kTechId.ShiftHive] = 10, [kTechId.CragHive] = 10, [kTechId.ShadeHive] = 10
}
kMilitaryProtocolPlayerResourcesPerKill = {
    [kTechId.Skulk] = 0.8, [kTechId.Gorge] = 1.2, [kTechId.Prowler] = 1.5, [kTechId.Lerk] = 2, [kTechId.Fade] = 3,[kTechId.Vokex] = 3, [kTechId.Onos] = 5,
}

kMarineRespawnTime = 9
kAlienSpawnTime = 10
kShiftPlayerEchoDuration = 2

kEggGenerationRate = 12  --13
kAlienEggsPerHive = 3

kWelderDropCost = 2
kWelderDropCooldown = 0

kMineResearchCost  = 10
kMineResearchTime  = 20

kGrenadeTechResearchCost = 10   --10
kGrenadeTechResearchTime = 20   --45

kMaxARCs = 6

kMineCost = 10
kMineDamage = 130
kDropMineCost = 12
kDropMineCooldown = 0

kShotgunTechResearchCost = 20
kShotgunTechResearchTime = 30
kShotgunCost = 20
kShotgunDropCost = 15
kShotgunDropCooldown = 0

kRifleDamage = 10
kRifleDamageType = kDamageType.Normal
kRifleClipSize = 50

kPistolRateOfFire = 0.01
kPistolDamage = 20

kShotgunDamage = 11.33 --11.33
kShotgunDamageType = kDamageType.Normal
kShotgunClipSize = 7
kShotgunBaseClipSize = 6
kShotGunClipNum = 3
kShotgunSpreadDistance = 10
kShotgunFireSpeedMult = 1.17
kShotgunBaseFireSpeedMult = 1.0
kShotgunWeapons1DamageScalar = 1.1
kShotgunWeapons2DamageScalar = 1.2
kShotgunWeapons3DamageScalar = 1.3

kHeavyMachineGunCost = 20
kHeavyMachineGunDropCost = 15
kHeavyMachineGunDropCooldown = 0

kHeavyMachineGunDamage = 7  --8
kHeavyMachineGunDamageType = kDamageType.MachineGun
kHeavyMachineGunClipSize = 150  --100
kHeavyMachineGunClipNum = 3 --4
kHeavyMachineGunRange = kRelevancyRangeCap
kHeavyMachineGunSecondaryRange = 1.1
kHeavyMachineGunSpread = Math.Radians(5)  --4

kCommandStationCost = 20
kCommandStationUpgradeCost = 10
kCommandStationUpgradeTime = 30
kUpgradedCommandStationCost = kCommandStationCost + kCommandStationUpgradeCost

kObservatoryCost = 10
kPhaseGateCost = 15
kPhaseTechResearchCost = 10

kPhaseTechResearchTime = 75

-- Standard Supply
kDragonBreathResearchCost = 30
kDragonBreathResearchCost = 30
kDragonBreathResearchTime = 60

--Explosive Supply
kMinesUpgradeResearchCost = nil--10
kMinesUpgradeResearchTime = nil--60
kGrenadeLauncherUpgradeResearchCost = 25
kGrenadeLauncherUpgradeResearchTime = 60
kMineDeployCost = 4


kMACEMPBlastResearchCost = 15
kMACEMPBlastResearchTime = 60
kMACEmpBlastDetectInterval = 0.5
kMACEmpBlastDetectRadius = kPowerSurgeEMPDamageRadius
kMACEmpBlastTriggerInterval = 5

kExtractorCost = 10
kPoweredExtractorCost = 20

kPoweredExtractorResearchCost = nil--10
kPoweredExtractorResearchTime = nil--60
kPoweredExtractorUpgradeCost = 25
kPoweredExtractorUpgradeTime = 30
kPoweredExtractorChargingInterval = 5
kPoweredExtractorDamageDistance = 5
kPoweredExtractorDamage = 40
kPoweredExtractorElectrifyDuration = 5

kGrenadeLauncherCost = 20
kGrenadeLauncherDropCost = 15
kGrenadeLauncherDropCooldown = 0

kGrenadeLauncherGrenadeDamageType = kDamageType.GrenadeLauncher
kGrenadeLauncherGrenadeDamage = 90

kGrenadeLauncherGrenadeDamageRadius = 4.8

kGrenadeLauncherClipSize = 4

kCombatBuilderResearchCost = 10
kCombatBuilderResearchTime = 20

--Armor Supply
kLifeSustainResearchCost = 15
kLifeSustainResearchTime = 60
kNanoArmorResearchCost = 30
kNanoArmorResearchTime = 90

--Revolver
kRevolverRateOfFire = 0.1
kRevolverDamage = 27.5
kRevolverDamageType = kDamageType.Normal
kRevolverClipSize = 6
kRevolverNumClips = 5
kRevolverCost = 0
--

--SubMachineGun
kSubMachineGunClipSize = 42
kSubMachineGunClipNum = 5
kSubMachineGunDamage = 11
kSubMachineGunDamageType = kDamageType.Normal
kSubMachineGunCost = 0
kSubMachineGunPointValue = 0
-- kSubMachineGunTechResearchCost = 15
-- kSubMachineGunTechResearchTime = 30
--

kRifleMeleeDamage = 10

--Knife
kKnifeDamage = 30
kKnifeRange = 1.3
kKnifeCost = 0
kKnifeDamageType = kDamageType.Light
--

kAxeDamage = 25
kAxeDamageType = kDamageType.Structural

--Light Machine Gun
kLightMachineGunClipSize = 50 
kLightMachineGunClipNum = 4
kLightMachineGunDamage = 10.8
kLightMachineGunDamageType = kDamageType.Normal
kLightMachineGunCost = 0
kLightMachineGunPointValue = 0

--Heavy Marine
kHeavyMarineHealth = 200
kHeavyMarineArmor = 150
kHeavyMarineArmorPerUpgradeLevel = 40


kFlamethrowerCost = 20
kFlamethrowerDropCost = 15
kFlamethrowerDropCooldown = 0

kFirePlayerDOTDelay = 1
kPlayerFireDOTPerSecond = 4
kDragonBreathPlayerFireDamagePerStack = { 0.7 , 0.8 , 0.9 , 1 }  kFlameThrowerPlayerFireDamagePerStack = { 5 , 5 , 5 , 5 }
kPlayerFireDamageMaxStack = { 12, 16, 20, 24 }

kFireStructureDOTDelay = 0.5
kStructureFireDOTPerSecond = 8.0
kDragonBreathStructureFireDamagePerStack = { kStructureFireDOTPerSecond / 100, kStructureFireDOTPerSecond / 90,kStructureFireDOTPerSecond/ 80, kStructureFireDOTPerSecond / 70 }--kStructureFireDOTPerSecond / 20, kStructureFireDOTPerSecond / 18, kStructureFireDOTPerSecond / 16, kStructureFireDOTPerSecond / 14}
kFlamethrowerStructureDamagePerStack = { kStructureFireDOTPerSecond, kStructureFireDOTPerSecond, kStructureFireDOTPerSecond, kStructureFireDOTPerSecond }
kStructureFireDamageMaxStack = { kStructureFireDOTPerSecond * 3 , kStructureFireDOTPerSecond * 4, kStructureFireDOTPerSecond * 5, kStructureFireDOTPerSecond * 6  }

kMinigunDamage = 12
kMinigunDamageType = kDamageType.Normal
kExoDualMinigunModifier = (kMinigunDamage - 2) / kMinigunDamage
kRailgunDamage = 10
kRailgunChargeDamage = 154
kRailgunDamageType = kDamageType.Normal
-- The last entry repeats for further targets, a 0 entry ends the pierce.
kRailgunPierceDamageScalars = { 1, 1, 0.5, 0.2 }
kRailgunRepeatDamageWindow = 0.5
kRailgunRepeatDamageScalar = 0.5
kRailgunRange = kMaxRelevancyDistance - 8

kPulseGrenadeDamageRadius = 4
kPulseGrenadeEnergyDamageRadius = 4
kPulseGrenadeDamage = 90  --75
kPulseGrenadeEnergyDamage = 35  --25

kClusterGrenadeDamageRadius = 10
kClusterGrenadeDamage = 72
kClusterGrenadeDamageType = kDamageType.ClusterFlame

kClusterFragmentDamageRadius = 6
kClusterFragmentDamage = 20
kClusterGrenadeFragmentDamageType = kDamageType.ClusterFlameFragment

kNerveGasDamagePerSecond = 50 kNerveGasRegenPerSecond = 10
kNerveGasDamageType = kDamageType.NerveGas
kNerveGasCloudRadius = 7

kInfantryPortalBuildTime = 7
kInfantryPortalCost = 15

kRoboticsFactoryCost = 10
kUpgradeRoboticsFactoryCost = 5
kUpgradeRoboticsFactoryTime = 20
kARCDamage = 570
kARCCost = 15
kARCBuildTime = 5
kMACCost = 4

kSentryDamage = 4 kSentryWeapon1Scalar = 1.125 kSentryWeapon2Scalar = 1.25 kSentryWeapon3Scalar = 1.375
kSentryCost = 3
kSentryBuildTime = 3
kSentryBatteryCost = 5
kSentryBatteryBuildTime = 5

kAdvancedArmoryUpgradeCost = 25
kAdvancedArmoryResearchTime = 90
kPrototypeLabCost = 15

kCannonTechResearchCost = 20
kCannonTechResearchTime = 75

kJetpackTechResearchCost = 25
kJetpackTechResearchTime = 120

kExosuitTechResearchCost = 20
kExosuitTechResearchTime = 60

kRoboticsFactoryBuildTime = 8

kJetpackCost = 25
kJetpackDropCost = 18
kJetpackDropCooldown = 0

--Cannon
kCannonCost = 25
kCannonDropCost = 18

kCannonDamage = 25
kCannonAoeDamage = 80
kCannonAoeRadius = 2.5
kCannonRateOfFire = 0.88
kCannonClipSize = 6
kCannonPointValue = 15
kCannonDamageType = kDamageType.Exosuit

kClawExosuitCost = 40
kClawExosuitDropCost = 28
kDualExosuitCost = 20
kDualRailgunExosuitCost = 20
kDualExosuitDropCost = 36
kDualWeaponTechResearchCost = 15
kDualWeaponTechResearchTime = 60
kExosuitCost = kClawExosuitCost
kExoFiringSpeedReduction = 0.08

--Bot aim
kBotSkillTierFloor = 2

kEarlyLifeformMinBiomass = {
    [kTechId.Fade] = 1,
    [kTechId.Vokex] = 1,
    [kTechId.Onos] = 1,
}

kOnosDevourCost = 10
kOnosDevourTime = 40

kUmbraBulletModifier = 0.8
kUmbraLifeformModifier = {
    Onos = 0.9,
}

kDevourEnergyCost = 45 kDevourMissedEnergyCost = 15
kDevourPunchDamage = 30 --100

kTunnelUpgradeTime = 60
kShiftTunnelUpgradeCost = 25
kShadeTunnelUpgradeCost = 15
kCragTunnelUpgradeCost = 15

kEggGestateTime = 15
kGorgeCost = 10
kGorgeEggCost = 15
kLerkCost = 21
kLerkEggCost = 30
kFadeCost = 37
kFadeEggCost = 70
kOnosCost = 62
kOnosEggCost = 100

kTunnelEntranceCost = 8
kTunnelExitCost = 6
kTunnelRelocateCost = 6

kResearchBioMassOneCost = 30
kBioMassOneTime = 45
kResearchBioMassTwoCost = 40
kBioMassTwoTime = 60
kResearchBioMassThreeCost = 60
kBioMassThreeTime = 90

kRecoverBioMassOneCost = 10
kRecoverBioMassOneTime = 15
kRecoverBioMassTwoCost = 15
kRecoverBioMassTwoTime = 20
kRecoverBioMassThreeCost = 20
kRecoverBioMassThreeTime = 25

kParasiteEnergyCost = 30
kAdrenalineParasiteEnergyCost = 17.5
kParasiteDamageType = kDamageType.Exosuit

kXenocideResearchCost = 20
kXenocideResearchTime = 60

kXenocideFuelCost = 35
kXenocideFuelTime = 120

kXenocideEnergyCost = 30
kXenocideDamageType = kDamageType.Structural
kXenocideDamage = 150  kXenocideFuelDamage = 200 --200
kXenocideRange = 9 kXenocideFuelRange = 12 -- 14
kXenocideDamageScalarEmptyHealth = 0.1 kXenocideDamageHealthScalar = 1 - kXenocideDamageScalarEmptyHealth
kXenocideSpawnReduction = 1 kXenocideFuelSpawnReduction = 0.6

kBileBombResearchCost = 10
kBileBombResearchTime = 40

--Lerk
kSpikeSpread = Math.Radians(3.8)
kUmbraResearchCost = 20
kSporesResearchCost = 20
kSporesResearchTime = 60

-- Prowler
kProwlerCost = 18 --14
kProwlerGestateTime = 6
kProwlerUpgradeCost = 1

kVolleySpread = Math.Radians(3)
kProwlerDamagePerPellet = 8 -- there are 6 pellets
kVolleyRappelDamageType = kDamageType.Normal
kVolleyEnergyCost = 7.0 --7.0
kVolleyWebTime = 2

kRappelDamage = 10 kRappelContinuousDamage = 5 kRappelContinuousDamageAgainstStructure = 80
kRappelReelReactionTime = 0.7 kRappelReelContinuousSpeed = 8 kRappelReelContinuousSpeedBMAC = 4
kRappelResearchCost = 10
kRappelResearchTime = 20
kRappelEnergyCost = 12
kRappelReelEnergyCost = 15
kRappelRange = 30

kAcidSprayResearchCost = 10
kAcidSprayResearchTime = 60
kAcidSprayEnergyCost = 24
kAcidSprayDamage = 20  -- 3 missiles
kAcidSprayDamageType = kDamageType.Corrode

-- Fade
kSwipeDamageType = kDamageType.Puncture
kSwipeDamage = 37.5
kSwipeEnergyCost = 7

kStabDamage = 119
kStabDamageType = kDamageType.Structural
kStabEnergyCost = 29

kStartBlinkEnergyCost = 11 --12
kBlinkEnergyCost = 30 --32
kHealthOnBlink = 0

--Vokex
kVokexCost = 42
kVokexUpgradeCost = 5

kSwipeShadowStepEnergyCost = 8
kVokexShadowStepEnergyCost = 13
kSwipeShadowStepDamage = 40
kVokexGestateTime = 25
kVokexEggCost = 80
kVokexBabblerShieldPercent = 0.25

kShadowStepResearchCost = 15
kShadowStepResearchTime = 40

kAcidRocketResearchCost = 25
kAcidRocketResearchTime = 40

kAcidRocketVelocity = 32
kAcidRocketEnergyCost = 10
kAcidRocketRoundPerSecond = 2.4
kAcidRocketBombDamageType = kDamageType.Corrode
kAcidRocketBombDamage = 25
kAcidRocketBombRadius = 0.3
kAcidRocketBombSplashRadius = 4.5
kAcidRocketBombDotIntervall = 0.4
kAcidRocketBombDuration = 3

kVortexShadowStepResearchCost = 30
kVortexShadowStepResearchTime = 90
kVortexLifetime = 6 kVortexInitTime = 0.5
kVortexRadius = 4
kVortexEnergyCost = 50
kVortexPlayerDamagePerSecond = 10 kVortexStructureDamagePerSecond = 80
kVortexSuckinVelocityPerSecond = 30

kVortexMaxDamageEndurance = 10 kVortexPerPlayerDamageEnduranceCostPerSecond = 1 --kVortexProjectileEnduranceCost = 0

-- Onos
kBoneShieldResearchCost = 20
kBoneShieldResearchTime = 40

kStompResearchCost = 25
kStompResearchTime = 90

kChargeEnergyCost = 22
kChargeDamage = 12

kBoneShieldCooldown = 16
kBoneShieldMinimumEnergyNeeded = 0
kBoneShieldMinimumFuel = 0.15
kBoneShieldMaxDuration = 10

kStompEnergyCost = 40
kStompDamageType = kDamageType.Structural
kStompDamage = 60
kStompFirstPDamage = 60  kStompDisruptTime = 3
kStompSecondPDamage = 20 kStompSecondDisruptTime = 1
kStompElseDamage = 10
kStompRange = 12

kDevourDisruptBMACTime = 4
kDisruptMarineTimeout = 4

kBabblerShieldPercent = 0.1
kSkulkBabblerShieldPercent = 0.23
kGorgeBabblerShieldPercent = 0.15
kLerkBabblerShieldPercent = 0.16
kFadeBabblerShieldPercent = 0.16
kProwlerBabblerShieldPercent = 0.18

kBabblerShieldMaxAmount = 120
kWebZeroVisDistance = 3.0
kWebFullVisDistance = 2.0
kWhipCost = 10
kShadeCost = 12
kShiftCost = 12
kCragCost = 12

kSpurCost = 15
kShellCost = 15
kVeilCost = 15

kContaminationCost = 5
kContaminationCooldown = 10
kBoneWallCost = 3
kDrifterCost = 6

kRuptureCost = 2
kRuptureCooldown = 4
kRuptureParasiteTime = 22
kRuptureBurstTime = 1.25 --Time before rupture "pops"
kRuptureEffectTime = 3
kRuptureEffectRadius = 8.7

kHydraDamage = 15
kHydraAttackDamageType = kDamageType.Normal
kHealsprayDamage = 10
kBabblerCost = 3

kEchoWhipCost = 2
kEchoCragCost = 2
kEchoShadeCost = 2
kEchoShiftCost = 2
kEchoVeilCost = 2
kEchoSpurCost = 2
kEchoShellCost = 2
kEchoEggCost = 1

kShadeHiveInkCooldown = 17.5
kNormalShadeInkCooldown = kShadeHiveInkCooldown + kShadeInkDuration
kShadeInkDuration = 6.3

kWhipSlapDamage = 50
kWhipBombardDamage = 45
kWhipBombardDamageType = kDamageType.Structural

kObservatoryScanCost = 4
kScanCooldown = 3
kObservatoryDistressBeaconCost = 10

kArmsLabCost = 20

kWeapons1ResearchCost = 20 kWeapons1ResearchTime = 75
kWeapons2ResearchCost = 35 kWeapons2ResearchTime = 90
kWeapons3ResearchCost = 45 kWeapons3ResearchTime = 120

kArmor1ResearchCost = 25 kArmor1ResearchTime = 75
kArmor2ResearchCost = 35 kArmor2ResearchTime = 105
kArmor3ResearchCost = 40 kArmor3ResearchTime = 120

kAdvancedMarineSupportResearchCost = 20
kAdvancedMarineSupportResearchTime = 90
kAmmoPackCost = 1
kAmmoPackCooldown = 0
kMedPackCost = 1
kMedPackCooldown = 0

kBMACMoveSpeedReduce = 0.4
kInfestationArmorSpeedModifier = 0.82     

kCatPackCost = 1
kCatPackCooldown = 0
kCatPackMoveAddSpeed = 1.25
kCatPackWeaponSpeed = 1.5
kCatPackDuration = 5
kCatPackPickupDelay = 4

kPowerSurgeCost = 3
kPowerSurgeCooldown = 5
kPowerSurgeDuration = 10
kPowerSurgeTriggerEMP = true
kPowerSurgeEMPDamage = 20  kEMPDamageWeapons1Scalar = 1.25 kEMPDamageWeapons2Scalar = 1.5 kEMPDamageWeapons3Scalar = 1.75
kPowerSurgeEMPDamageRadius = 6
kPowerSurgeEMPElectrifiedDuration = 2
kEMPBlastRepeatDamageWindow = 1
kEMPBlastRepeatDamageScalar = 0.35

kNanoShieldPlayerDuration = 3
kNanoShieldStructureDuration = 5
kNanoShieldCost = 3
kNanoShieldCooldown = 5
kNanoShieldDamageReductionDamage = 0.68

kDeployOrderCooldown = 10

kWelderPointValue = 1
kSelfWeldAmount = 5
kPlayerArmorWeldRate = 20

kCombatBuilderCost = 3
kCombatBuilderDropCost = 5
kCombatBuilderPointValue = 2

kMarineSentryCost = 2
kMarineSentryPersonalCost = 7
kMarineSentryDamage = 3  kMarineSentryWeapon1Scalar = 1.11  kMarineSentryWeapon2Scalar = 1.22 kMarineSentryWeapon3Scalar = 1.33
kMarineSentryBuildTime = 3

kWeaponCacheCost = 3
kWeaponCachePersonalCost = 10
kWeaponCacheBuildTime = 6
kWeaponCachePersonalCarries = 1
kMarineSentryPersonalCarries = 2

kBioformSuppressorCost = 50
kBioformSuppressorSupply = 120
kBioformSuppressorEngagementDistance = 5
kBioformSuppressorBuildTime = 60

kBioformSuppressProtocolCost = 0
kBioformSuppressProtocolTime = 30
kBioformSuppressRange = 58

kMotionTrackInterval = 12
kMotionTrackMinSpeed = 6
kMotionTrackResearchCost = 35
kMotionTrackResearchTime = 90

kSporeMineCost = 0
kSporeMineBuildTime = 4
kNumSporeMinesPerGorge = 1
kSporeMineDamage = 125 -- per second
kSporeMineDamageType = kDamageType.Corrode
kSporeMineDamageDuration = 3
kSporeMineDamageRadius = 5
kSporeMineDotInterval = 0.4

kSporeMineCloudCastRadius = 20
kSporeMineCloudCastInterval = 3
kSporeMineCloudTravelSpeed = 5

--Babbler Egg

--Explode
kBabblerEggBuildTime = 8
kNumBabblerEggsPerGorge = 1
kBabblerEggDamage = 125
kBabblerEggDamageType = kDamageType.Corrode
kBabblerEggDamageDuration = 3
kBabblerEggDamageRadius = 7
kBabblerEggDotInterval = 0.4

kBabblerPheromoneEnergyCost = 12
kBabblerDamage = 8
kBabblerExplosionRange = 4
kBabblerExplosionDamage = 16
kBabblerDamageType = kDamageType.Normal
kBabblerCost = 0

--Hatch
kBabblerExplodeAmount = 6
kBabblerEggHatchInterval = 3
kBabblerEggHatchRadius = 27

kDrifterHatchTime = 12
kDrifterParasiteTime = 12
kDrifterParasiteRange = 5
--
kMarkerCost = 0 kMarkerCooldown = 5 
kRallyCost = 0 kRallyCooldown = 30
kRallyRadius = 4
kRallyResultDuration = 5
kRallyScoreEachDuration = 2
kRallyPResEachDuration = 0.2

kGorgeDropCooldown = 1
kGorgeDropEnergyReductionPerBiomass = 0.05
kGorgeDropCooldownReductionPerBiomass = 0.05
kGorgeReductionMin = 0.1

kHydraCost = 0
kDropHydraEnergyCost = 40
kClogCost = 0
kTunnelBuildTime = 18.5

kBalanceOffInfestationHurtPercentPerSecond = 0.02
kMinOffInfestationHurtPerSecond = 20

kOriginFormResearchCost = 0
kOriginFormResearchTime = 12

kOnInfestationHealPercentPerSecond = 0.005
kOnInfestationMinHealPerSecond = 10

kMarineStructureRegenInterval = 1
kMarineStructureRegenPercentPerSecond = 0.005
kMarineStructureRegenMinPerSecond = 5

kGorgeAbilitiesCost = {
    [kTechId.Hydra] = 0, [kTechId.Clog] = 0, [kTechId.Web] = 0,[kTechId.SporeMine] = 0, [kTechId.BabblerEgg] = 3,
    [kTechId.Cyst] = 0.5,  [kTechId.Egg] = 1.5, [kTechId.Tunnel] = 6, [kTechId.TunnelExit] = 2,
    [kTechId.Whip] = 8, [kTechId.Shift] = 15, [kTechId.Shade] = 15, [kTechId.Crag] = 15,
    [kTechId.Spur] = 12, [kTechId.Shell] = 12, [kTechId.Veil] = 12,
    [kTechId.Harvester] = 8, [kTechId.ShiftHive] = 40, [kTechId.CragHive] = 40, [kTechId.ShadeHive] = 40,
}

kGorgeStructureScorePerRes = 0.3
kOriginPersonalResourcesPerKill = {
    [kTechId.Marine] = 2, [kTechId.JetpackMarine] = 3, [kTechId.Exo] = 4, [kTechId.Exosuit] = 2,
}

kGorgeHiveBuildTime = kHiveBuildTime

kOriginFormAdditionalTRes = 40
kOriginFormInitialGorgePRes = 60
kOriginFormExtraGorgePRes = 20
kOriginFormTeamResourceFetchThreshold = 10
kOriginFormTeamResScalarHiveCount = { 0.5 , 0.25 , 0.125 , 0.125 , 0.125 , 0.125, 0.125}
kHiveDestroyedRefundFractions = { 1.5, 1.2, 1, 0.5 }
kHiveDestroyedRefundDefault = 0.5

kBiomassPerTower = {0,1,3,6}
function GetOriginFormBiomassLevel(count)
    local level = 0
    for _,v in ipairs(kBiomassPerTower) do
        if count >= v then
            level = level + 1
        end
    end
    return level
end

kTechRespawnTimeExtension = 
{
    --[kTechId.Armor1] = 0,[kTechId.Weapons1] = 0, [kTechId.Observatory] = 0,
    --[kTechId.MinesTech] = 0,[kTechId.ShotgunTech] = 0,
    [kTechId.Armor2] = 1, [kTechId.Weapons2] = 1,
    [kTechId.Armor3] = 2, [kTechId.Weapons3] = 2,
    --[kTechId.PhaseGate] = 0, [kTechId.AdvancedArmory] = 0,
    [kTechId.ExosuitPrototypeLab] = 2, [kTechId.JetpackPrototypeLab] = 2, [kTechId.CannonPrototypeLab] = 2,
    --[kTechId.DragonBreath] = 2, [kTechId.ArmorRegen] = 2,  [kTechId.MotionTrack] = 2, --[kTechId.MACEmpBlast] = 1,[kTechId.GrenadeLauncherUpgrade] = 1,
    
    --[kTechId.BioMassOne] = 0, [kTechId.BioMassTwo] = 0, 
    [kTechId.BioMassThree] = 1, [kTechId.BioMassFour] = 1, 
    [kTechId.BioMassFive] = 1, [kTechId.BioMassSix] = 1,
    --[kTechId.TwoVeils] = 1,[kTechId.ThreeVeils] = 1,[kTechId.TwoShells] = 1,[kTechId.ThreeShells] = 1,[kTechId.TwoSpurs] = 1, [kTechId.ThreeSpurs] = 1,
    [kTechId.BioMassSeven] = 2, [kTechId.BioMassEight] = 2,
    [kTechId.BioMassNine] = 2, [kTechId.BioMassTen] = 2,
    --[kTechId.BioMassEleven] = 1, [kTechId.BioMassTwelve] = 1,
}

kDOTPlayerDamageMaxLifeTime = 2

kPushBackMass = 100
--Phantom (Shade Hive branch)
kPhantomCost = 0
kPhantomCooldown = {20, 15, 8}

kCommanderAggressiveTechs = {
    --Marine
    --[kTechId.AmmoPack] = 0.5,
    [kTechId.MedPack] = 1,
    [kTechId.CatPack] = 0.5,
    [kTechId.NanoShield] = 0.5,
    [kTechId.PowerSurge] = 0.5,
    [kTechId.MineDeploy] = 0.25,
    --[kTechId.AmmoPack] = 1,
    [kTechId.Scan] = 0.25,

    [kTechId.DropWelder] = 0.5,
    [kTechId.DropCombatBuilder] = 0.5,
    [kTechId.DropShotgun] = 0.2,
    [kTechId.DropMines] = 0.2,
    [kTechId.DropHeavyMachineGun] = 0.2,
    [kTechId.DropGrenadeLauncher] = 0.2,
    [kTechId.DropFlamethrower] = 0.2,
    [kTechId.DropCannon] = 0.2,
    [kTechId.DropJetpack] = 0.2,
    [kTechId.DropDualMinigunExosuit] = 0.2,
    [kTechId.DropDualRailgunExosuit] = 0.2,
    [kTechId.DropClawMinigunExosuit] = 0.2,
    [kTechId.DropClawRailgunExosuit] = 0.2,


    --Alien
    [kTechId.Rupture] = 1,
    [kTechId.Contamination] = 0.5,
    [kTechId.HealWave] = 1,
    [kTechId.NutrientMist] = 0.5,

    [kTechId.DrifterEgg] = 0.2,
    [kTechId.EnzymeCloud] = 1,
    [kTechId.Hallucinate] = 1,
    [kTechId.MucousMembrane] = 1,
    [kTechId.ShadeInk] = 1,
    [kTechId.Storm] = 1,
}

kCommanderAggressiveCreditMax = 40
