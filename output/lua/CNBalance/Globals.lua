kSuicideDelay = 10

kNS2PlusPlayTestItemId = 9002

debug.appendtoenum(kPlayerStatus, "Devoured")
debug.appendtoenum(kPlayerStatus, "Axe")
debug.appendtoenum(kPlayerStatus, "Knife")
debug.appendtoenum(kPlayerStatus, "Welder")

debug.appendtoenum(kPlayerStatus, "Pistol")
debug.appendtoenum(kPlayerStatus, "Revolver")
debug.appendtoenum(kPlayerStatus, "SubMachineGun")
debug.appendtoenum(kPlayerStatus, "LightMachineGun")

debug.appendtoenum(kPlayerStatus, "Cannon")

debug.appendtoenum(kPlayerStatus, "Prowler")
debug.appendtoenum(kPlayerStatus, "ProwlerEgg")

debug.appendtoenum(kPlayerStatus, "Vokex")
debug.appendtoenum(kPlayerStatus, "VokexEgg")

debug.appendtoenum(kDeathMessageIcon, "Devour")
debug.appendtoenum(kDeathMessageIcon, "Volley")
debug.appendtoenum(kDeathMessageIcon, "Rappel")
debug.appendtoenum(kDeathMessageIcon, "AcidSpray")
debug.appendtoenum(kDeathMessageIcon, "Revolver")
debug.appendtoenum(kDeathMessageIcon, "SubMachineGun")
debug.appendtoenum(kDeathMessageIcon, "Cannon")
debug.appendtoenum(kDeathMessageIcon, "LightMachineGun")
debug.appendtoenum(kDeathMessageIcon, "Knife")
debug.appendtoenum(kDeathMessageIcon, "CombatBuilder")
debug.appendtoenum(kDeathMessageIcon, "SporeMine")
debug.appendtoenum(kDeathMessageIcon, "TeamBuildAbility")
debug.appendtoenum(kDeathMessageIcon, "AcidRocket")
debug.appendtoenum(kDeathMessageIcon, "ShadowStep")

debug.appendtoenum(kMinimapBlipType, "HeavyMarine")
debug.appendtoenum(kMinimapBlipType, "DevouredPlayer")
debug.appendtoenum(kMinimapBlipType, "BioformSuppressor")

debug.appendtoenum(kMinimapBlipType, "Prowler")
debug.appendtoenum(kMinimapBlipType, "Vokex")
debug.appendtoenum(kMinimapBlipType, "WeaponCache")
debug.appendtoenum(kMinimapBlipType, "MarineSentry")
debug.appendtoenum(kMinimapBlipType, "BabblerEgg")
debug.appendtoenum(kMinimapBlipType, "SporeMine")
debug.appendtoenum(kMinimapBlipType, "Pheromone_Defend")
debug.appendtoenum(kMinimapBlipType, "Pheromone_Threat")
debug.appendtoenum(kMinimapBlipType, "Pheromone_Expand")
debug.appendtoenum(kMinimapBlipType, "DeployOrder")

debug.appendtoenum(kMinimapBlipType, "ClawMinigunExo")
debug.appendtoenum(kMinimapBlipType, "ClawRailgunExo")
debug.appendtoenum(kMinimapBlipType, "DualRailgunExo")

debug.appendtoenum(kMinimapBlipType, "CommandStationOccupied")
debug.appendtoenum(kMinimapBlipType, "HiveFresh")
debug.appendtoenum(kMinimapBlipType, "HiveFreshOccupied")
debug.appendtoenum(kMinimapBlipType, "HiveOccupied")
debug.appendtoenum(kMinimapBlipType, "HiveMature")
debug.appendtoenum(kMinimapBlipType, "HiveMatureOccupied")
debug.appendtoenum(kMinimapBlipType, "WhipMature")
debug.appendtoenum(kMinimapBlipType, "ARCDeployed")
debug.appendtoenum(kMinimapBlipType, "ARCRoboticsFactory")

rawset(kMinimapBlipType, "ExoPrototypeLab", kMinimapBlipType.PrototypeLab)
rawset(kMinimapBlipType, "NestSentry", kMinimapBlipType.Sentry)

function GetPlayersAboveLimit(team)
    local info = GetTeamInfoEntity(team)
    if not info then return 0 end
    return math.max(0,info.playerCount - kMatchMinPlayers)
end

local kEndGameBegin = 1500
local kEndGameTolerance = 600

function GetRespawnTimeExtend(player,teamIndex, _gameLength)
    --_gameLength = _gameLength * 60
    local x = _gameLength
    
    local respawnParam =  Clamp(math.max(0,x - kEndGameBegin) / kEndGameTolerance,0,1)
    respawnParam = respawnParam * respawnParam
    local respawnExtension = Lerp(0,12,respawnParam)

    local teamExtension = math.max( GetPlayersAboveLimit(teamIndex) , 0 ) * 1
    for k,v in pairs(kTechRespawnTimeExtension) do
        if GetHasTech(player,k) then
            teamExtension = teamExtension + v
        end
    end

    local info = GetTeamInfoEntity(teamIndex)
    if info and info.numInfantryPortals then 
        teamExtension = teamExtension + math.max(info.numInfantryPortals - 2,0) * -1
    end
    
    -- Military Protocol: extra respawn time, 1 - pow(t/720, 2) curve (stays high early), 0 after 12 min
    if GetHasTech(player, kTechId.MilitaryProtocol) then
        teamExtension = teamExtension + math.floor(15 * Clamp(1 - math.pow(_gameLength / 720, 2), 0, 1))
    end
    return respawnExtension + teamExtension
end
