function Player:GetWeaponClipSize()
    local weapon = self:GetActiveWeapon()

    if weapon then
        if weapon:isa("ClipWeapon") then
            return weapon:GetClipSize()
        end
    end

    return 0
end


function PlayerUI_GetTeamRespawnInfo()
    local teamType = PlayerUI_GetTeamType()
    local respawnCount = 0

    local teamInfo = GetTeamInfoEntity(teamType)
    if teamInfo then
        if teamType == kTeam2Index then
            respawnCount = teamInfo:GetEggCount()
        elseif teamType == kTeam1Index then
            respawnCount = teamInfo.numInfantryPortals
        end
    end

    return teamType, respawnCount

end


function PlayerUI_GetDeadlockTimeLeft()

    local gameInfo = GetGameInfoEntity()
    if not gameInfo then return 99999 end
    local teamNumber = PlayerUI_GetTeamNumber()
    if teamNumber ~= kTeam1Index and teamNumber ~= kTeam2Index then return 99999 end

    local state = gameInfo:GetState()
    if state ~= kGameState.PreGame and state ~= kGameState.Countdown then
        if state ~= kGameState.Started then
            return 99999
        else
            local teamInfo = GetTeamInfoEntity(teamNumber )
            if teamInfo then
                return math.floor(teamInfo.deadlockTime - Shared.GetTime())
            end
        end
    end

    return 99999

end

kWelderWeaponColor = Color(1, 1, 1, 1)

local function GetColorForWeapon(unit)
    local WeaponColor = false
    if unit:isa("ClipWeapon") then
        if unit:isa("Shotgun") then
            WeaponColor = Color(0, 1, 0, 1) -- green
        elseif unit:isa("Flamethrower") then
            WeaponColor = Color(1, 1, 0, 1) -- yellow
        elseif unit:isa("GrenadeLauncher") then
            WeaponColor = Color(1, 0, 1, 1) -- magenta
        elseif unit:isa("HeavyMachineGun") then
            WeaponColor = Color(0.9, 0, 0, 1) -- red
        elseif unit:isa("Cannon") then
            WeaponColor = Color(1, 0.5, 0, 1) -- orange
        else
            WeaponColor = Color(0, 1, 1, 1) -- teal
        end
    elseif unit:isa("Welder") then
        WeaponColor = kWelderWeaponColor
    end
    return WeaponColor
end

local function GetWeaponInfo(unit, player)

    local clipFractionInWeapon = false
    local WeaponColor = false

    -- for weapons on ground
    if (player:isa("Marine") or player:isa("MarineCommander")) and unit.weaponWorldState == true then
        WeaponColor = GetColorForWeapon(unit)

        if unit:isa("ClipWeapon") then
            clipFractionInWeapon = unit:GetClipFraction()
        end
    end

    -- for weapons on marines
    if player:isa("MarineCommander") and (unit:isa("Marine") or unit:isa("Exo")) and unit.GetAbilityClipFraction then
        clipFractionInWeapon = unit:GetAbilityClipFraction(player)
    end

    return WeaponColor, clipFractionInWeapon
end

local basePlayerUI_GetStatusInfoForUnit = PlayerUI_GetStatusInfoForUnit
function PlayerUI_GetStatusInfoForUnit(player, unit)
    local unitState = basePlayerUI_GetStatusInfoForUnit(player, unit)
    if unitState then
        unitState.WeaponColor, unitState.ClipFractionInWeapon = GetWeaponInfo(unit, player)
        if player:isa("Marine") and Client.GetOptionBoolean("wd_enabled", true) and unit.weaponWorldState == true and unit.GetExpireTimeFraction and not unit:isa("Rifle") and not unit:isa("Pistol") then
            unitState.IsCrossHairTarget = true
            unitState.AbilityFraction = unit:GetExpireTimeFraction()
            unitState.IsWorldWeapon = true
        end
    end
    return unitState
end
