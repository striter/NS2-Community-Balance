
Script.Load("lua/bots/BotDebug.lua")
Script.Load("lua/bots/CommonActions.lua")
Script.Load("lua/bots/CommonMarineActions.lua")
Script.Load("lua/bots/BrainSenses.lua")
Script.Load("lua/bots/BotAim.lua")


local kMarineTakeTerritoryRange = 75
local kStructureUrgencyFalloffDist = 40
local kTunnelNearOursRange = 25
local kTunnelStandoffDist = 5
local kTunnelStrafeFlipTime = 1.5
local kNearbyStructureRange = 25
local kMarineAwaitEarlyResDropLimit = 1
local kMarineSquadAloneDist = 12
local kMarineSquadJoinDist = 6
local kMarineSquadSearchDist = 50
local kMarineSquadBaseDist = 20
local kMarineSquadTimeout = 15
local kMarineSquadCooldown = 30
local kMarineDefendStructureRange = 40
local kMarineDefendResTowerRange = 75
local kMarineShopNearDist = 10
local kMarineRichPres = 75
local kMarineExoEscortRange = 30
local kShotgunStructureRange = 5
local kJetpackChaseTime = 20
local kWeaponChaseStallTime = 6
local kMarineDefendResponders = 2
local kMarineAwaitResDropWait = 0.75
local kMarineAwaitResDropBots = 2
local kMarineAwaitResNodeSkipTime = 60
local kMarineSecureStandDist = 6
local kMarineSecureWaitTime = 45
local kMarineSecureGuardTime = 30
local kMarinePost = { peekDepth = 5, arriveDist = 4, legTime = 12, longRange = 22, kiteDist = 12, lostSightHold = 3 }
local kMarinePushGroupRange = 15
local kMarinePushSoloSkillTier = 6
local kMarinePushStageTimeout = 20
local kMarineSoloPushWindow = 60
local kMarineSoloPushThreatAge = 10
local kMarineBotPingSoloDist = 30
local kMarineBuddyWaitTime = 15
local kMarineBuddyStandDist = 4
local kMarineBuddyHumanAFKTime = 30
local kMarineSecureSkipTime = 60

function GetExtractorCapForRoundTime(minutes)
    if minutes < 3 then
        return 5
    elseif minutes < 5 then
        return 6
    end
    return math.huge
end

-- Cysts alone do not block an extractor: marine structures may stand on infestation and the holder shoots the cysts.
function GetIsRoomDroppableOrCystOnly(location, teamNumber)
    if not location or location == "" then
        return false
    end
    local group = GetLocationContention():GetLocationGroup(location)
    if not group then
        return false
    end
    if group:GetIsSafeForStructureDrop(teamNumber, false) then
        return true
    end
    if #group:GetPlayersForTeamType(kTeam2Type) > 0 then
        return false
    end
    for _, id in ipairs(group:GetStructuresForTeamType(kTeam2Type)) do
        local ent = Shared.GetEntity(id)
        if ent and not ent:isa("Cyst") then
            return false
        end
    end
    return true
end
local kMarineChaseLostMemoryTime = 5
local kMarineImmediateThreatThreshold = 1.0
local kMarinePingLifeTime = 30.0
local kMarinePingAbandonTime = 120
local kMarineEvalImmediateThreatTime = 1.0
local kDefaultMarineEnagementRange = 10
local kMarineOnGuardChaseThreatTime = 0.8
local kMarinePressureEnemyThreshold = 0.7
local kMarineCombatRetreatRange = 40
local kMarineCombatRetreatHealth = 0.3
local kMarineTopUpRange = 15
local kMarineTopUpHealth = 0.7
local kMarineDefendOrderStandoff = 4 -- OrdersMixin completes Defend only within 5 m of the target origin
local kMarineUnreachableHeight = 2.0 -- a skulk bites 1.97 m up from the floor
local kMarineUnreachableStandoff = 8
local kMarineUnreachableGiveUpTime = 5
local kMarineUnreachableIgnoreTime = 15
local kMarineUnreachableMovedDist = 3
local kMarineUnreachableCheckInterval = 0.5
local kMarineUnreachableVentExtents = Vector(0.6, 0.6, 0.6)
local kMarineUnreachableOffMeshDist = 1.0

------------------------------------------
--  Data includes values, but also functions.
--  We put them in this file so we can easily hotload it and iterate live.
--  Nothing in this file should affect other game state, except where it is used.
------------------------------------------

local GetPhaseDistanceForMarine = GetPhaseDistanceForMarine

------------------------------------------
--  Handles things like using phase gates
------------------------------------------
local function PerformMove( marinePos, targetPos, bot, brain, move, isUseMove, sprintOverride )
    PROFILE("MarineBrain - PerformMove")

    local marine = bot:GetPlayer()
    local teamBrain = brain.teamBrain
    local dist, gate = GetPhaseDistanceForMarine( bot:GetPlayer(), targetPos, brain.lastGateId )

    if dist > 10 and sprintOverride ~= false then
    --sprint as often as possible
        --TODO For Veteran personas, switch to welder/axe for moar-sp3eDz
        move.commands = AddMoveCommand(move.commands, Move.MovementModifier)
    end

    GetBotDebuggingManager():UpdateBotDebugSectionField(bot:GetId(), kBotDebugSection.ActionWeight, "Phase Gate", gate and gate:GetId() or "None")
    
    --This is done in order to ensure consistent and smooth interaction with gates. Otherwise,
    --Marines can get "stuck" on the side of a gate, because they stupidly just move in a straight-line
    --McG: Be very, very careful when touching anything in this conditional statement...lest you unleash an edge-case hell-hole...
    if gate ~= nil then

        local gatePos = gate:GetOrigin()

        teamBrain:AddPlayerToPGQueue(gate:GetId(), marine:GetId())

        local distanceToGate = GetBotWalkDistance(bot:GetPlayer(), gate)
        if distanceToGate > 15 then -- Don't bother with micro-adjustments if we too far
            bot:GetMotion():SetDesiredMoveTarget( gatePos )
            bot:GetMotion():SetDesiredViewTarget( nil )
        else

            -- We're close enough to the phase gate, try and
            -- do our phase-gate entry if we're next in line

            -- We are in "close enough to wait" distance, do nothing until it's our turn.
            if distanceToGate <= 7 then

                if teamBrain:GetIsNextForPGQueue(marine:GetId()) then

                    GetBotDebuggingManager():UpdateBotDebugSectionField(bot:GetId(),
                            kBotDebugSection.ActionWeight,
                            "PG Status",
                            "Our turn! Moving to gate...")

                    local offset = 1.315    --Front/Rear points from gate origin (facing)
                    local toGateFrontPoint = gate:GetOrigin() + gate:GetCoords().zAxis * offset
                    local toGateRearPoint = gate:GetOrigin() + -gate:GetCoords().zAxis * offset

                    local frontPathPoint = Pathing.GetClosestPoint(toGateFrontPoint)
                    local rearPathPoint = Pathing.GetClosestPoint(toGateRearPoint)

                    local frontPointMeshDist = frontPathPoint:GetDistance(toGateFrontPoint)
                    local isFrontPointValid = frontPointMeshDist > 0.001 or frontPointMeshDist < 0.5

                    local rearPointMeshDist = rearPathPoint:GetDistance(rearPathPoint)
                    local isRearPointValid = rearPointMeshDist > 0.001 or rearPointMeshDist < 0.5

                    local gateFrontDist = (toGateFrontPoint - marinePos):GetLength()
                    local gateRearDist = (toGateRearPoint - marinePos):GetLength()

                    local gateToPos
                    if isFrontPointValid and isRearPointValid then
                        gateToPos = ( gateFrontDist < gateRearDist and frontPathPoint or rearPathPoint )
                    else
                        gateToPos = (isFrontPointValid and frontPathPoint) or
                                    (isRearPointValid and rearPathPoint) or
                                    gate:GetOrigin()
                    end

                    local gatePosDist = GetBotWalkDistance(marine, gateToPos, gate:GetLocationName())
                    if gatePosDist > offset and not brain.phaseGateMovingDir then
                        bot:GetMotion():SetDesiredMoveTarget( gateToPos )
                    else

                        brain.phaseGateMovingDir = true
                        --slow down, _try_ not to spaz

                        move.commands = RemoveMoveCommand(move.commands, Move.MovementModifier) --for "safety"

                        --Move in direction from nearest TO-GATE point (front/rear) forward toward origin and slightly past it
                        local moveDir = (gate:GetOrigin() - marinePos):GetUnit()

                        --This is such a train-wreck ....so, we HAVE to set a move-target, otherwise bad edge-cases happen
                        --And we HAVE to set the move-direction, because Bots have a mental break-down if a Point is off nav-mesh
                        --Which...ALL PG _phase-triggers_ will always be off nav-mesh. Man this is so clunky.
                        bot:GetMotion():SetDesiredMoveDirection( moveDir )
                        bot:GetMotion():SetDesiredViewTarget( gate:GetOrigin() )

                    end

                else

                    GetBotDebuggingManager():UpdateBotDebugSectionField(bot:GetId(),
                            kBotDebugSection.ActionWeight,
                            "PG Status",
                            "Waiting for turn")

                    -- Stay still, not our turn
                    bot:GetMotion():SetDesiredMoveTarget( nil )

                    -- Look at next in queue
                    local nextEntId = teamBrain:GetNextInQueue(gate:GetId())
                    local nextEnt = nextEntId and Shared.GetEntity(nextEntId)
                    if nextEnt then
                        bot:GetMotion():SetDesiredViewTarget( nextEnt:GetEyePos() )
                    end

                end

            else -- Get to "close enough to wait" distance, so just move normally toward it
                bot:GetMotion():SetDesiredMoveTarget( gatePos )
                bot:GetMotion():SetDesiredViewTarget( nil )
            end

        end

        brain.lastGateId = gate:GetId()

    else

        brain.phaseGateMovingDir = false
        teamBrain:RemovePlayerFromPGQueue(marine:GetId())
        bot:GetMotion():SetDesiredMoveTarget( targetPos )
        bot:GetMotion():SetDesiredViewTarget( nil )
        brain.lastGateId = nil  --very important this gets cleared
        
        -- do a jump... we're probably stuck
        if dist < 1.5 and math.abs(marinePos.y - targetPos.y) > 1.0 then
            move.commands = AddMoveCommand(move.commands, Move.Jump)
        end
        
        --TODO Review & revise below, those won't maintain flight...needs to be like Gorge slide + energy management (fuel)
        if marine:isa("JetpackMarine") and marine:GetFuel() > 0.91 and (not marine:GetIsOnGround() or marine:GetFuel() > 0.96) then

            -- Jetpackers shouldn't use thrusters if they are trying to build something and they're close to it
            if not isUseMove or (isUseMove and dist >= 5) then
                move.commands = AddMoveCommand(move.commands, Move.Jump)
                move.commands = AddMoveCommand(move.commands, Move.Crouch)
            end

        end

    end

end

function kMarinePost.Hold(bot, brain, marine, move, lookPos)
    local now = Shared.GetTime()
    local origin = marine:GetOrigin()
    if not brain.holdAnchor or origin:GetDistance(brain.holdAnchor) > 8 then
        brain.holdAnchor = Vector(origin)
        brain.holdPos = nil
    end

    if not brain.holdPos or now > brain.holdUntil or origin:GetDistance(brain.holdPos) < 1 then
        brain.holdSide = -(brain.holdSide or 1)
        local facing = lookPos and GetNormalizedVectorXZ(lookPos - brain.holdAnchor) or GetRandomDirXZ()
        local side = Vector(-facing.z, 0, facing.x) * (brain.holdSide * (2 + math.random() * 2))
        brain.holdPos = brain.holdAnchor + side
        brain.holdUntil = now + 2.5
    end

    PerformMove( origin, brain.holdPos, bot, brain, move )
    if lookPos then
        LookAroundAtTarget( bot, marine, lookPos )
    else
        LookAroundRandomly( bot, marine )
    end
end

local function SwitchToPrimary(marine)
    local primaryWeapon = marine:GetWeaponInHUDSlot(1)
    if primaryWeapon then
    --check for existence of weapon, just in case odd dropping behavior occurred
        marine:SetActiveWeapon(primaryWeapon:GetMapName(), true)
    end
end

local function SwitchToWelder(marine)
    local welder = marine:GetWeapon( Welder.kMapName )
    if welder then
        marine:SetActiveWeapon(Welder.kMapName, true)
    end
end

local function SwitchToPistol(marine)
    local weapon = marine:GetWeapon( Pistol.kMapName )
    if weapon and weapon:GetAmmo() / weapon:GetMaxAmmo() > 0.0 then
        marine:SetActiveWeapon(Pistol.kMapName, true)
    else
        SwitchToPrimary(marine)
    end
end

local function SwitchToMelee(marine)
    local weapon = marine:GetWeaponInHUDSlot(3)
    if weapon then
        marine:SetActiveWeapon(weapon:GetMapName(), true)
    end
end

local function SwitchToMine(marine)
    local weapon = marine:GetWeaponInHUDSlot(4)
    if weapon then
        marine:SetActiveWeapon(weapon:GetMapName(), true)
    end
end

local function SwitchToExploreWeapon(marine, senses)

    local primaryClipFraction = senses:Get("clipFraction")
    if primaryClipFraction > 0 then
        SwitchToPrimary(marine)
        return
    end

    local secondaryClipFraction = senses:Get("pistolClipFraction")
    if secondaryClipFraction > 0 then
        SwitchToPistol(marine)
        return
    end

    SwitchToMelee(marine)

end

local kMarineWeaponEngagementRanges = nil

--Note: Be sure and make sure the desired Weapon, for callee context, is set before this is called
--TODO Review and look into potentially moving ALL weapon range values into Balance (or similar) instead of defined LOCALLY in the damned weapon files
local function GetEffectiveRangeForWeapon(marine)
    local weapon = marine:GetActiveWeapon()
    if weapon then

        if not kMarineWeaponEngagementRanges then
        --weapon map names are not in scope when this file is first loaded
            kMarineWeaponEngagementRanges = {}
            kMarineWeaponEngagementRanges[Rifle.kMapName] = 22
            kMarineWeaponEngagementRanges[Pistol.kMapName] = 22
            kMarineWeaponEngagementRanges[Shotgun.kMapName] = 12
            kMarineWeaponEngagementRanges[Flamethrower.kMapName] = 7
            kMarineWeaponEngagementRanges[HeavyMachineGun.kMapName] = 22
            kMarineWeaponEngagementRanges[GrenadeLauncher.kMapName] = 20
            kMarineWeaponEngagementRanges[Welder.kMapName] = 1.5
            kMarineWeaponEngagementRanges[Axe.kMapName] = 1.5
        end

        local weaponMapName = weapon:GetMapName()
        if kMarineWeaponEngagementRanges[weaponMapName] then
            return kMarineWeaponEngagementRanges[weaponMapName]
        end
    end
    return kDefaultMarineEnagementRange
end

local function PerformAttackStructure( eyePos, target, lastSeenPos, bot, brain, move )
    PROFILE("MarineBrain - PerformAttackStructure")

    assert(target ~= nil )

    local player = bot:GetPlayer()
    local time = Shared.GetTime()
    
    local sighted 
    if not target.GetIsSighted then
        sighted = true
    else
        sighted = target:GetIsSighted()     --??? How does this make sense for BOTS, they're ServerWorld ONLY
    end

    local aimPos = sighted and GetBestAimPoint( target ) or (lastSeenPos + Vector(0,0.1,0))
    local dist = (eyePos - target:GetOrigin()):GetLength() --GetDistanceToTouch(eyePos, target)
    local doFire = false
    
    -- Avoid doing expensive vis check if we are too far
    local hasClearShot = false
    local idealWeapRange = GetEffectiveRangeForWeapon(player)
    local upperWepRange = idealWeapRange
    local lowerBound = idealWeapRange * 0.3
    local lowerWepRange = lowerBound > 1.25 and lowerBound or 1.25  --help welding
    local weaponType = player:GetActiveWeapon():GetMapName()
    -- pellet spread wastes most of a shotgun at its lifeform range; whips and hydras shoot back, so keep it
    local shootsBack = target:isa("Whip") or target:isa("Hydra")
    if weaponType == Shotgun.kMapName and not shootsBack then
        upperWepRange = kShotgunStructureRange
    end

    if dist <= 35 then
        hasClearShot = bot:GetBotCanSeeTarget( target )
    end

    if weaponType == GrenadeLauncher.kMapName then
        dist = math.max(0, dist - (HasMixin(target, "Extents") and target:GetExtents():GetLengthXZ() or 0))
    end

    if not hasClearShot then
        -- a tunnel mouth is walkable, so closing in on its centre walks the marine into it
        if target:isa("TunnelEntrance") and dist < kTunnelStandoffDist then
            local strafeSign = math.floor(time / kTunnelStrafeFlipTime) % 2 == 0 and 1 or -1
            bot:GetMotion():SetDesiredViewTarget( aimPos )
            bot:GetMotion():SetDesiredMoveTarget( nil )
            bot:GetMotion():SetDesiredMoveDirection( player:GetViewCoords().xAxis * strafeSign )
        else
            PerformMove( eyePos, aimPos, bot, brain, move )
        end

    else

        if dist < upperWepRange then
            doFire = true
        elseif not target:isa("Whip") then
            PerformMove( eyePos, aimPos, bot, brain, move )
        end

        if weaponType == GrenadeLauncher.kMapName and dist <= lowerWepRange then
        --backwards, until distance where we won't blow ourselves to bits
            doFire = false
            bot:GetMotion():SetDesiredViewTarget(aimPos)
            local facing = player:GetViewAngles():GetCoords().zAxis
            bot:GetMotion():SetDesiredMoveDirection(-facing)    --FIXME Need some more spatial checks here...could just back into a wall forever...
            if math.random() < 0.185 then
                --TODO randomly strafe left/right for X dist (factor of distTo?)
            end
            --Log(" [PerformAttackStructure] In range with LOS, reposition, TOO CLOSE")
        end

        if doFire then
            --BOT-FIXME GLs need to take self vs target height diff into account, badly. Otherwise it'll blow itself up if a cyst is on a platform, etc.
            if weaponType == GrenadeLauncher.kMapName then

                --local offset = (target:isa("Cyst") or target:isa("Egg") or target:isa("Embryo") ) and Vector(0,0,0) or Vector(0,0.35,0)
                local aimDir = Ballistics.GetAimDirection( eyePos, target:GetEngagementPoint(), GrenadeLauncher.kGrenadeSpeed + player:GetVelocity():GetLength() ) 
                local aimTarg = aimDir + Vector( eyePos.x, eyePos.y, eyePos.z )

                doFire = bot.aim and bot.aim:UpdateAim(target, aimTarg, kBotAccWeaponGroup.Bullets) --TODO Make GL/Balistic acc grp

            elseif target:isa("Embryo") then
                bot:GetMotion():SetDesiredViewTarget( aimPos )

            else
                doFire = bot.aim:UpdateAim(target, aimPos, kBotAccWeaponGroup.Bullets)

            end
            
            -- clear move target here so it can be overridden later while firing if target is a whip
            bot:GetMotion():SetDesiredMoveTarget( nil )
            bot:GetMotion():SetDesiredMoveDirection( nil )

        end

        --FIXME This needs a thing similar to Use Positions ....just static offsets (which could be randomly rotated, etc.)
        if target:isa("Whip") and dist <= Whip.kRange * 1.2 then
            --??? find nav spot X away that has LOS ....yikes...AND not in range of OTHER Whips, etc...shit...
            bot:GetMotion():SetDesiredViewTarget(aimPos)
            local facing = player:GetViewAngles():GetCoords().zAxis
            bot:GetMotion():SetDesiredMoveDirection(-facing)    --FIXME Need some more spatial checks here...could just back into a wall forever...
        end

        if doFire then

            move.commands = AddMoveCommand( move.commands, Move.PrimaryAttack )
            bot.lastAimPos = aimPos
            brain.lastShootingTime = Shared.GetTime()
            
        end

    end

end


local kMarineNoAimClasses = { Clog = true, Babbler = true, Cyst = true } -- "Drifter"

local kJetpackHoverHeights = { Skulk = 3.0, Onos = 4.5 } -- bite reaches 1.97 m above the floor, gore 4.2 m
local kJetpackCombatRange = 12 -- kStompRange; stomp only hits grounded marines
local kJetpackCombatTakeoffFuel = 0.5
local kJetpackCombatLandFuel = 0.15
local kJetpackCeilingProbe = 6
local kJetpackCeilingClearance = 0.5
local kJetpackHeadroomInterval = 1 / 6

local function GetWantsJetpackThrust(brain, player, target, dist, time, canHover, canDodge)
    local fuel = player:GetFuel()
    local onGround = player:GetIsOnGround()
    if onGround then
        brain.jetpackLanding = fuel < kJetpackCombatTakeoffFuel
    elseif fuel < kJetpackCombatLandFuel then
        brain.jetpackLanding = true
    end

    local hover = kJetpackHoverHeights[target:GetClassName()]
    if hover and dist < kJetpackCombatRange then
        if brain.jetpackLanding or not canHover then
            return false
        end
        local origin = player:GetOrigin()
        local ground = BotPathing_GetClosestPoint(player, origin)
        local height = ground and origin.y - ground.y or 0
        if time - brain.jetpackHeadroomTime > kJetpackHeadroomInterval then
            brain.jetpackHeadroomTime = time
            local eyePos = player:GetEyePos()
            local trace = Shared.TraceRay(eyePos, eyePos + Vector(0, kJetpackCeilingProbe, 0), CollisionRep.Default, PhysicsMask.AllButPCsAndRagdolls, EntityFilterAll())
            brain.jetpackHeadroom = trace.fraction * kJetpackCeilingProbe
        end
        return height < hover and height + brain.jetpackHeadroom - kJetpackCeilingClearance >= hover
    end

    if canDodge and onGround and fuel > 0.3 and brain.lastJumpDodge + 2 < time then
        brain.lastJumpDodge = time
        return true
    end
    return false
end

local function GetIsIgnoredUnreachable(brain, mem)
    return brain.ignoredTargetId == mem.entId and Shared.GetTime() < brain.ignoredTargetUntil
        and mem.lastSeenPos:GetDistance(brain.ignoredTargetPos) < kMarineUnreachableMovedDist
end

local function GetIsTargetUnreachable(brain, player, target, time)
    local stale = time - brain.unreachCheckTime
    if brain.unreachTargetId ~= target:GetId() or stale > kMarineUnreachableGiveUpTime then
        brain.unreachTargetId = target:GetId()
        brain.unreachable = false
        brain.unreachHitPos = nil
        stale = kMarineUnreachableCheckInterval
    end
    if stale >= kMarineUnreachableCheckInterval then
        brain.unreachCheckTime = time
        local pos = target:GetOrigin()
        local ground = BotPathing_GetClosestPoint(player, pos)
        local offMeshSq = ground and (pos - ground):GetLengthSquared() or 0
        -- Vent polys are only on the small agent's mesh. The flag query is a box overlap, so it also finds a vent
        -- mouth beside a target standing on the marine mesh. GetClosestPoint returns its input when no poly is near.
        local unreachable = ((offMeshSq == 0 or offMeshSq > kMarineUnreachableOffMeshDist * kMarineUnreachableOffMeshDist)
                and Pathing.GetIsFlagSetForAgent(Pathing.Agent_Small, pos, kMarineUnreachableVentExtents, Pathing.PolyFlag_Vent) == true)
            or (ground ~= nil and target:GetIsOnGround() and pos.y - ground.y > kMarineUnreachableHeight)
            or BotPathing_GetIsBehindFloor(player, pos)
        if unreachable and not brain.unreachable then
            brain.unreachSince = time
            brain.unreachBestDist = math.huge
            brain.unreachHitPos = nil
        end
        brain.unreachable = unreachable
    end
    return brain.unreachable
end

local function PerformAttackEntity( eyePos, target, lastSeenPos, bot, brain, move )
    PROFILE("MarineBrain - PerformAttackEntity")

    assert(target ~= nil )

    local player = bot:GetPlayer()
    local time = Shared.GetTime()
    
    local sighted 
    if not target.GetIsSighted then
        -- Print("attack target has no GetIsSighted: %s", target:GetClassName() )
        sighted = true
    else
        sighted = target:GetIsSighted()
    end
    
    local aimPos = sighted and GetBestAimPoint( target ) or (lastSeenPos + Vector(0,0.1,0))
    local dist = GetDistanceToTouch( eyePos, target, GetBotLocationHint(player) )
    local doFire = false
    local shouldStrafe = false
    local isDodgeable = target:isa("Player") or target:isa("Babbler")
        
    --local aimPosPlusVel = aimPos + (target.GetVelocity and target:GetVelocity() or 0) * math.min(dist,1) / math.min(player:GetMaxSpeed(),5) * 3

    -- Avoid doing expensive vis check if we are too far
    local hasClearShot = false
    local activeWepIdealRange = GetEffectiveRangeForWeapon(player)
    -- rifle, pistol, heavy machine gun: nothing to gain from closing in on a melee team
    local isRanged = activeWepIdealRange >= kMarinePost.longRange
    if dist < 32.5 or dist < 45 and isRanged then
        hasClearShot = bot:GetBotCanSeeTarget( target )
    end

    local unreachable = target:isa("Player") and GetIsTargetUnreachable(brain, player, target, time)
    if unreachable then
        local hitTime = target:GetTimeOfLastDamage() or 0
        if hitTime > brain.unreachSince then
            local attacker = Shared.GetEntity(target:GetAttackerIdOfLastDamage())
            if attacker == player then
                brain.unreachSince = hitTime
                brain.unreachHitPos = Vector(player:GetOrigin())
            elseif attacker and HasMixin(attacker, "Team") and attacker:GetTeamNumber() == player:GetTeamNumber() then
                brain.unreachSince = hitTime
            end
        end
        if time - brain.unreachSince > kMarineUnreachableGiveUpTime then
            brain.ignoredTargetId = target:GetId()
            brain.ignoredTargetPos = Vector(lastSeenPos)
            brain.ignoredTargetUntil = time + kMarineUnreachableIgnoreTime
            brain.unreachTargetId = Entity.invalidId
            return
        end
    end

    local approachRange = activeWepIdealRange
    if brain.lastAttackApproachRange == -1 then
    --reset to "default"
        brain.lastAttackApproachRange = activeWepIdealRange * 0.5  --treat as radius
    end

    if not hasClearShot then 

        if unreachable then
            local standoffDist = (aimPos - eyePos):GetLengthXZ()
            if brain.unreachHitPos then
                if brain.unreachHitPos:GetDistance(player:GetOrigin()) > 1.5 then
                    PerformMove( eyePos, brain.unreachHitPos, bot, brain, move )
                else
                    bot:GetMotion():SetDesiredMoveTarget( nil )
                end
            elseif standoffDist > kMarineUnreachableStandoff then
                PerformMove( eyePos, aimPos, bot, brain, move )
                if standoffDist < brain.unreachBestDist - 0.5 then
                    brain.unreachBestDist = standoffDist
                    brain.unreachSince = time
                end
            else
                bot:GetMotion():SetDesiredMoveTarget( nil )
            end
            bot:GetMotion():SetDesiredViewTarget( aimPos )
        elseif isRanged and dist <= activeWepIdealRange and time - (bot.lastSeenEnemy or 0) < kMarinePost.lostSightHold then
            -- it just broke line of sight: following it round the corner is how a rifle dies to a skulk
            kMarinePost.Hold( bot, brain, player, move, aimPos )
        elseif dist > brain.lastAttackApproachRange then
            PerformMove( eyePos, aimPos, bot, brain, move )

        else
                    
            local pathIdx = bot:GetMotion():GetPathIndex()
            local pathPoints = bot:GetMotion():GetPath()
            local newMoveTarg
            
            if pathPoints ~= nil and #pathPoints > 0 then
                local mOrg = player:GetOrigin()
                local steps = 9
                if steps + pathIdx > #pathPoints then
                --auto-clamp so we don't need to deal with nil
                    steps = #pathPoints
                end
                
                local tick = 1
                local curApproachDist = brain.lastAttackApproachRange
                --backwards, so we're starting from the target

            --FIXME/TODO What this needs to do is form an arc, angle (interior of arc facing target)
            --around near-end path points. Thus, strafing in semi-circles towards a valid attack angle...as is, below still just closes range.
            ----Worth noting, the same method could be reused, but inverted to strafe AWAY from  close-range attackers
                for i = #pathPoints - 1, (#pathPoints - (steps + 1)), -1 do   --don't use end point, for obvious reasons

                    local pd = pathPoints[i]
                    local ptD = (pd - aimPos):GetLength()

                    if ptD < curApproachDist and ptD > curApproachDist * 0.5 then
                    --we're inside out ideal range, make this our approach point
                        newMoveTarg = pd
                        break
                    end

                    curApproachDist = math.floor(curApproachDist * 0.9)
            
                    tick = tick + 1
                    if tick >= steps then
                        break
                    end

                end

                brain.lastAttackApproachRange = curApproachDist
            end

            newMoveTarg = Pathing.FindRandomPointAroundCircle( newMoveTarg == nil and aimPos or newMoveTarg, brain.lastAttackApproachRange, 1.5 )

            --FIXME Marine needs to understand if target is approaching or leaving (heading vec, compared to ours)

            bot:GetMotion():SetDesiredViewTarget( aimPos )
            -- FindRandomPointAroundCircle returns the world origin when no polygon is near the circle centre
            if newMoveTarg and newMoveTarg:GetLengthSquared() > 0 then
                bot:GetMotion():SetDesiredMoveTarget( newMoveTarg )
            end
            --shouldStrafe = true
            
            doFire = false

        end

    else
    --LOS, by deduction, try to find ideal spot

        bot.lastSeenEnemy = time

        local dir = GetNormalizedVectorXZ( target:GetOrigin() - player:GetOrigin() )
        local dot = target.GetVelocity and GetNormalizedVectorXZ(target:GetVelocity()):DotProduct(dir) or 0

        if dist <= 40 and dist > activeWepIdealRange and dot < -0.5 then
            bot:GetMotion():SetDesiredMoveTarget( nil ) --halt and let them come to us
            doFire = isRanged

        elseif dist > activeWepIdealRange then

            shouldStrafe = true
            doFire = true
            if isRanged then
                bot:GetMotion():SetDesiredMoveTarget( nil )
            end

        elseif dist > 6.5 then

            if isDodgeable then
                bot:GetMotion():SetDesiredMoveTarget( nil )
                bot:GetMotion():SetDesiredMoveDirection( player:GetViewCoords().zAxis * -1 )
                shouldStrafe = true
            end

            doFire = true

        else
            shouldStrafe = true
            doFire = true
            bot:GetMotion():SetDesiredViewTarget( aimPos )
        end
        
        if doFire and kMarineNoAimClasses[target:GetClassName()] and hasClearShot then
        -- this is a hack because there's a bug somewhere...
            doFire = true
            shouldStrafe = false    --doing so just mucks up the aim
            aimPos = target:GetEngagementPoint()
            bot:GetMotion():SetDesiredViewTarget( aimPos )

            --stop moving and kill
            bot:GetMotion():SetDesiredMoveTarget( nil )
            bot:GetMotion():SetDesiredMoveDirection( nil )
        else
            -- UpdateAim must also run while holding fire, or the acquisition delay never elapses
            local acquired = bot.aim:UpdateAim(target, aimPos, kBotAccWeaponGroup.Bullets)
            doFire = doFire and acquired

        end

        local weapon = player:GetActiveWeapon()

        if weapon and weapon:GetMapName() == GrenadeLauncher.kMapName then

            -- fall back if we have a grenade launcher and we'd blow ourselves up
            if dist < 5.5 then
                doFire = false
                shouldStrafe = false

                bot:GetMotion():SetDesiredMoveTarget( nil )
                bot:GetMotion():SetDesiredMoveDirection(player:GetViewCoords().zAxis * -1)
            end

        end

    end

    local retreating = false
    local armoryData = brain:GetSenses():Get("nearestArmory")
    local armory = armoryData.armory

    -- fall back on the armory while still shooting, instead of trading at low health
    if armory and armoryData.distance < kMarineCombatRetreatRange and player:GetHealthFraction() < kMarineCombatRetreatHealth and isDodgeable then
        local touchDist = GetDistanceToTouch( eyePos, armory, GetBotLocationHint(player) )
        if touchDist > 1.35 then
            PerformMove( player:GetOrigin(), armory:GetEngagementPoint(), bot, brain, move )
        else
            bot:GetMotion():SetDesiredMoveTarget( nil )
        end
        bot:GetMotion():SetDesiredViewTarget( aimPos )

        retreating = true
    end

    local strafing = false
    if shouldStrafe and not retreating then
    -- good distance, or panic mode. strafe with some regularity, but somewhat random

        local strafeTarget = (eyePos - aimPos):CrossProduct(Vector(0,1,0))
        strafeTarget:Normalize()
        
        strafeTarget = strafeTarget * bot:GetMotion():GetJukeSign()
        --BOT-TODO Above needs to be a LOT more reactive/dynamic (e.g. look at target's velocity, etc.)

        if hasClearShot and isRanged and dist < kMarinePost.kiteDist and target:isa("Player") and not target:isa("Gorge") then
            strafeTarget = strafeTarget + GetNormalizedVectorXZ(eyePos - aimPos)
            strafeTarget:Normalize()
        end
        
        if strafeTarget:GetLengthSquared() > 0 then

            bot:GetMotion():SetDesiredMoveDirection(strafeTarget)
            strafing = true

            --Don't randomly jump when enemy is 15+ meters away
            if not player:isa("JetpackMarine") and dist < 6 and brain.lastJumpDodge + 2 < time then
                brain.lastJumpDodge = Shared.GetTime()
                move.commands = AddMoveCommand(move.commands, Move.Jump)
            end

        end

    end

    if player:isa("JetpackMarine") and not retreating
            and GetWantsJetpackThrust(brain, player, target, dist, time, hasClearShot and not unreachable, strafing) then
        move.commands = AddMoveCommand(move.commands, Move.Jump)
    end

    if doFire and not kMarineNoAimClasses[target:GetClassName()] then
        doFire = bot.aim:GetIsFacingAim(target)
    end

    if doFire then

        move.commands = AddMoveCommand( move.commands, Move.PrimaryAttack )
        bot.lastAimPos = aimPos
        bot.lastAimTargetId = target:GetId()
        brain.lastShootingTime = Shared.GetTime()

        if (not bot.lastHostilesTime or bot.lastHostilesTime < Shared.GetTime() - 45) and isDodgeable then
            CreateVoiceMessage( player, kVoiceId.MarineHostiles )
            --bot:SendTeamMessage("Enemy contact!", 60)
            bot.lastHostilesTime = Shared.GetTime()
        end
        
    else
    
        if hasClearShot then
            -- UpdateAim has no aim point on the first sample of a track
            if not bot:GetMotion():GetDesiredViewTarget() then
                bot:GetMotion():SetDesiredViewTarget( aimPos )
            end

        elseif (brain.lastShootingTime and brain.lastShootingTime > Shared.GetTime() - 0.5) then
            -- blindfire at same old spot
            if bot.lastAimPos and bot.lastAimTargetId == target:GetId() then
                bot:GetMotion():SetDesiredViewTarget( bot.lastAimPos  )
                move.commands = AddMoveCommand( move.commands, Move.PrimaryAttack )
            end

        elseif not retreating and dist < 15.0  then
            if not bot.lastAimCheatTime or bot.lastAimCheatTime + 0.5 < Shared.GetTime() or bot.lastAimTargetId ~= target:GetId() then
                bot.lastAimCheatTime = Shared.GetTime()
                bot.lastAimPos = aimPos
                bot.lastAimTargetId = target:GetId()
            end

            if bot.lastAimPos then
                bot:GetMotion():SetDesiredViewTarget(bot.lastAimPos)
            end
        else
            bot.lastAimPos = nil
        end

    end

    -- Draw a red line to show what we are trying to attack
    if gBotDebug:Get("debugall") or brain.debug then

        if doFire then
            DebugLine( eyePos, aimPos, 0.0,   1,0,0,1, true)
        else
            DebugLine( eyePos, aimPos, 0.0,   1,0.5,0,1, true)
        end

    end
    
end

local function PerformAttack( eyePos, mem, bot, brain, move ) 
    assert( mem )

    local target = Shared.GetEntity(mem.entId)
    assert(target ~= nil)

    if target:isa("Player") then
        PerformAttackEntity( eyePos, target, mem.lastSeenPos, bot, brain, move )
    else
        PerformAttackStructure( eyePos, target, mem.lastSeenPos, bot, brain, move )
    end 

end

local kDefaultUseRange = 1.35
local kMoveUseRange = 1.05

--Use positions:
--      x
--   x [t] x
--      x
local kMarineDefaultUsePositions = 
{
    Vector(kMoveUseRange,  0, 0),  -- West
    Vector(0,              0, -kMoveUseRange), -- North   
    Vector(0,              0,  kMoveUseRange),  -- South
    Vector(-kMoveUseRange, 0, 0)  -- East
}

--Use positions:
--   x  x  x
--     [t]
local kMarinePowerPointUsePositions = 
{
    Vector(0,              0, kMoveUseRange),
    Vector( kMoveUseRange, 0, kMoveUseRange),
    Vector(-kMoveUseRange, 0, kMoveUseRange),
}

local function PerformMoveToUsePosition( marine, target, bot, brain, move )
    PROFILE("MarineBrain - PerformMoveToUsePosition")
    assert(target)

    local targCoords = target:GetCoords()
    local usePositions = nil
    local slotIdx = 1

    if target:isa("PowerPoint") then
        usePositions = kMarinePowerPointUsePositions
    else
        usePositions = kMarineDefaultUsePositions
    end

    -- cache which 'side' of the target we want to attempt to approach
    if brain.lastUseTargetId == target:GetId() and brain.lastUseTargetSide then

        slotIdx = brain.lastUseTargetSide

    else

        slotIdx = math.random(1, #usePositions)

        brain.lastUseTargetId = target:GetId()
        brain.lastUseTargetSide = slotIdx

    end

    local useGoalDist = GetBotWalkDistance(marine, target)

    if useGoalDist < 5 then
    --remove sprint, to increase position accuracy
        move.commands = RemoveMoveCommand( move.commands, Move.MovementModifier )
    end

    if useGoalDist > kPlayerUseRange then
    --Only move if we're outside use-range, regardless of "ideal" position. Stops jitter/spaz movement

        local worldUsePosition = target:GetOrigin() + targCoords:TransformVector(usePositions[slotIdx])
        PerformMove( marine:GetOrigin(), worldUsePosition, bot, brain, move, true ) -- isUseMove is for jetpacks so they can build smoothly
    end

end

local function PerformUse(marine, target, bot, brain, move)
    PROFILE("MarineBrain - PerformUse")

    assert(target)
    local usePos = target:GetEngagementPoint()
    local dist = GetDistanceToTouch(marine, target)     --BOT-FIXME This does NOT take into account the orientation of target (hence why Robo causes problems!)

    local hasClearShot = dist < 5 and bot:GetBotCanSeeTarget( target )
    
    if not hasClearShot or math.random() < 0.01 then
    -- cannot see it yet - keep moving
        PerformMoveToUsePosition( marine, target, bot, brain, move )

    elseif dist < (target.GetUseMaxRange and target:GetUseMaxRange() or kPlayerUseRange) then
        -- close enough to just use
        bot:GetMotion():SetDesiredViewTarget( usePos )
        bot:GetMotion():SetDesiredMoveTarget( nil )
        move.commands = AddMoveCommand( move.commands, Move.Use )

    else
        PerformMoveToUsePosition( marine, target, bot, brain, move )
    end

end

local function PerformWeld(marine, target, bot, brain, move)    --BOT-FIXME Needs to use same UsePosition when not welding player, otherwise, try to get behind them
    PROFILE("MarineBrain - PerformWeld")

    assert(target)
    
    local dist = GetDistanceToTouch(marine:GetEyePos(), target, GetBotLocationHint(marine))
    local isPlayer = target:isa("Player")
    local hasClearShot = dist < 5 and bot:GetBotCanSeeTarget( target )
    local weldPercent = (target.GetWeldPercentage and target:GetWeldPercentage())
    local wasWelded = weldPercent ~= brain.lastWeldPercent or (not brain.lastWeldTime or brain.lastWeldTime < Shared.GetTime() - 2)

    if not hasClearShot then
    -- cannot see it yet - keep moving
        PerformMoveToUsePosition( marine, target, bot, brain, move )

    elseif dist < 2.4 and wasWelded then
    -- close enough to just PrimaryAttack

        bot:GetMotion():SetDesiredViewTarget( target:GetEngagementPoint() )
        bot:GetMotion():SetDesiredMoveTarget( nil )
        
        move.commands = AddMoveCommand( move.commands, Move.PrimaryAttack )
        
        if (not bot.lastCoveringTime or bot.lastCoveringTime < Shared.GetTime() - 45) and isPlayer then
            CreateVoiceMessage( bot:GetPlayer(), kVoiceId.MarineCovering )
            bot.lastCoveringTime = Shared.GetTime()
        end
        
    else
        PerformMoveToUsePosition( marine, target, bot, brain, move )

        move.commands = AddMoveCommand( move.commands, Move.PrimaryAttack )
        
        if isPlayer and not target:GetIsVirtual() then
            bot:SendTeamMessage("Let me weld you, " .. target:GetName(), 70)
        end
    end
    
    if not brain.lastWeldTime or brain.lastWeldTime < Shared.GetTime() - 2 then
        brain.lastWeldPercent = weldPercent
        brain.lastWeldTime = Shared.GetTime()
    end
    
    -- no need not to sprint...  McG: NOT true...why sprint
    move.commands = AddMoveCommand( move.commands, Move.MovementModifier )
    
end

local function GetIsUseOrder(order)
    return order:GetType() == kTechId.Construct 
            or order:GetType() == kTechId.AutoConstruct
            or order:GetType() == kTechId.Build
end

local kMarineGoodWeapons = { Shotgun = true, HeavyMachineGun = true, Flamethrower = true, GrenadeLauncher = true }

local function HasGoodWeapon(marine)
    local primaryWep = marine:GetWeaponInHUDSlot(1)
    if not primaryWep then return false end

    return kMarineGoodWeapons[primaryWep:GetClassName()] == true
    --[[
    return 
        marine:GetWeapon( Shotgun.kMapName ) or 
        marine:GetWeapon( HeavyMachineGun.kMapName ) or 
        marine:GetWeapon( Flamethrower.kMapName ) or
        marine:GetWeapon( GrenadeLauncher.kMapName )
    --]]
end

-- Return an estimate of how well this bot is able to respond to a target based on its distance
-- from the target. Linearly decreates from 1.0 at 30 distance to 0.0 at 150 distance
local function EstimateBotResponseUtility(marine, target)
    local mloc = marine:GetLocationName()
    local tloc = target:GetLocationName()

    if mloc == tloc then
        return 1.0
    end

    local dist = GetBotWalkDistance(marine, target)
    if dist <= 30.0 then
        return 1.0
    else
        return math.max(0.0, 1.0 - ( (dist - 30.0) / 120.0 ))
    end
end

local function GetIsBarredFromHome(teamBrain, marine)
    return not teamBrain:GetIsHomeLocation(marine:GetLocationName()) and not teamBrain:GetIsHomeDefender(marine)
end

local kMinePriority = {
    [kMinimapBlipType.Extractor] = 1,
    [kMinimapBlipType.Observatory] = 2,
    [kMinimapBlipType.PhaseGate] = 3,
    [kMinimapBlipType.InfantryPortal] = 4
}

---------------------------------------------------------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------------------------------------------


---------------------------------------------------------------------------------------------------
--  Objective Actions 

local kMarineBrainObjectiveActionTypesOrderScale = 100

--Note: all of these action can be overridden by kMarineBrainActionTypes, but when no kMarineBrainActionTypes is set
--then these take precendence. Thus, granting a "planning/decision" step, and then a "reaction" step for Marine bots.
local kMarineBrainObjectiveTypes = enum({
    "FollowOrders",
    "RespondToThreat",
    "GotoCommPing",
    "TakeTerritory",
    "HealByNearestArmory",
    "Retreat",
    "DefendNearbyStructures",
    "RespondToLowThreat",
    "BuyWelder",
    "RepairPower",
    "BuildStructure",
    "PlaceMines",
    "ReinforceLane",
    "AwaitLaneBuddy",
    "SecureResPoint",
    "BuyExo",
    "BuyWeapons",
    "BuyJetpack",
    "PressureEnemyNaturals",
    "SquadUp",
    "BuyMines",
    "GuardNearestHuman",
    "GuardNearestExo",
    "AwaitEarlyResPlacement",
})

local MarineObjectiveWeights = MakeBotActionWeights(kMarineBrainObjectiveTypes, kMarineBrainObjectiveActionTypesOrderScale)

local function GetMarineObjectiveBaselineWeight( actionId )
    assert(kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes[actionId]], "Error: Invalid MarineBrain action-id passed")

    local totalActions = #kMarineBrainObjectiveTypes
    local actionOrderId = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes[actionId]] --numeric index, not string

    --invert numeric index value and scale, the results in lower value, the higher the index. Which means
    --the Enum of actions is shown and used in a natural order (i.e. order of enum value declaration IS the priority)
    local actionWeightOrder = totalActions - (actionOrderId - 1)
    
    --final action base-line weight value
    return actionWeightOrder * kMarineBrainObjectiveActionTypesOrderScale
end

-- a marine standing at the shop, or one sitting on a pile of pres, buys before a commander ping, TakeTerritory
-- or SquadUp pull it away again; fed test rounds left bots at 100 pres with rifles for minutes, pinged all along
local function GetMarineShopWeight( actionId, shopDist, marine )
    if shopDist and (shopDist < kMarineShopNearDist or marine:GetResources() >= kMarineRichPres) then
        return GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.GotoCommPing ) + 0.5
    end
    return GetMarineObjectiveBaselineWeight( actionId )
end


-------------------------------------------------
-- Objective Validators

-- cannot possibly hope to engage and defeat a threat
local function GetIsTooSpentToRespond(brain, marine)
    return brain:GetSenses():Get("ammoFraction") < 0.15 or marine:GetHealthFraction() < 0.2
end

-- Goal validators and executors live in two tables: LuaJIT allows 200 locals per function,
-- and with one local each the main chunk of this file sat at that limit.
local kValidate, kExec = {}, {}

kValidate.RespondToThreats = function( bot, brain, marine, action )
    if not action.threat then
        return false
    end

    if GetIsTooSpentToRespond(brain, marine) then
        return false
    end

    ---@type TeamBrain.Memory
    local memory = action.threat

    -- if the entity doesn't exist, the threat is dead
    local target = Shared.GetEntity(memory.entId)
    if not target then
        return false
    end

    if brain.teamBrain:GetIsHomeGuarded(memory.lastSeenLoc or target:GetLocationName(), memory.btype) and GetIsBarredFromHome(brain.teamBrain, marine) then
        return false
    end

    -- if the threat doesn't have a memory in the team brain anymore, go check it out anyways if it was recent
    -- (if the threat finished biting a structure it won't be "known" after a short delay, but we should still secure the area)
    local hasMem = brain.teamBrain:GetMemoryOfEntity(memory.entId)
    if hasMem or memory.lastSeenTime + kMarineChaseLostMemoryTime > Shared.GetTime() then
        return true
    end

    return false
end

local kHivePush = { maxOthers = 5, stageMinDist = 25, stageMaxDist = 45, group = 3, wait = 40, window = 60, freshUrgency = 10, recheckTime = 5, roomChaseDist = 15 }

-- bots heading for the same hive hold short of it until three are staged, then all go in together
function kHivePush.GetIsReleased(teamBrain, marine, hiveId)
    local now = Shared.GetTime()
    teamBrain.hivePushes = teamBrain.hivePushes or {}
    local push = teamBrain.hivePushes[hiveId]
    if not push then
        push = { staged = {} }
        teamBrain.hivePushes[hiveId] = push
    end

    if now < (push.goUntil or 0) then
        return true
    end

    local numStaged = 0
    for id, time in pairs(push.staged) do
        if now - time < 2 then
            numStaged = numStaged + 1
        else
            push.staged[id] = nil
        end
    end

    if numStaged == 0 then
        push.startTime = now
    end
    if not push.staged[marine:GetId()] then
        numStaged = numStaged + 1
    end
    push.staged[marine:GetId()] = now

    if numStaged >= kHivePush.group or now - push.startTime > kHivePush.wait then
        push.goUntil = now + kHivePush.window
        push.startTime = nil
        push.staged = {}
        return true
    end

    return false
end

function kHivePush.GetIsBuiltHive(mem)
    local hive = mem.btype == kMinimapBlipType.Hive and Shared.GetEntity(mem.entId)
    return hive and hive:GetIsBuilt()
end

function kHivePush.GetMaxOthers(mem)
    if mem.btype ~= kMinimapBlipType.Hive then
        return 1
    end
    return kHivePush.GetIsBuiltHive(mem) and kHivePush.maxOthers or math.huge
end

-- Same weapon, ammo and health gates as the TakeTerritory builder: a goal given up for a hive
-- that TakeTerritory then refuses would be picked again and dropped again
function kHivePush.GetCanTakeFreshHive(brain, marine)
    local senses = brain:GetSenses()
    local primaryWep = marine:GetWeaponInHUDSlot(1)
    if not primaryWep or primaryWep:GetMapName() == HeavyMachineGun.kMapName
            or senses:Get("ammoFraction") <= 0.2 or marine:GetHealthFraction() <= 0.2 then
        return false
    end

    local threat = senses:Get("biggestStructureThreat")
    return threat ~= nil and threat.memory.btype == kMinimapBlipType.Hive and not kHivePush.GetIsBuiltHive(threat.memory)
end

-- An unbuilt hive in reach beats the goal a marine holds: held goals are never re-scored, so they must give way.
-- Rechecked every few seconds only: the sense walks every team memory.
function kHivePush.GetIsCalledAway(brain, marine)
    local now = Shared.GetTime()
    if now < (brain.freshHiveCheckTime or 0) then
        return false
    end
    brain.freshHiveCheckTime = now + kHivePush.recheckTime

    return kHivePush.GetCanTakeFreshHive(brain, marine)
end

kValidate.TakeTerritory = function( bot, brain, marine, action )

    -- structure we're attempting to destroy to take territory is dead
    if not Shared.GetEntity(action.threat.entId) then
        return false
    end

    -- we've lost the memory of this structure, abort
    if not brain.teamBrain:GetMemoryOfEntity(action.threat.entId) then
        return false
    end

    if brain.teamBrain:GetIsHomeGuarded(action.location, action.threat.btype) and GetIsBarredFromHome(brain.teamBrain, marine) then
        return false
    end

    local numAssigned = brain.teamBrain:GetNumOtherBotsWithGoalDetails(bot, action.name, "location", action.location)
    -- Too many bots assigned, bail out!
    if numAssigned >= kHivePush.GetMaxOthers(action.threat) + 1 then
        return false
    end

    if (action.threat.btype ~= kMinimapBlipType.Hive or kHivePush.GetIsBuiltHive(action.threat)) and kHivePush.GetIsCalledAway(brain, marine) then
        return false
    end

    local sdb = brain:GetSenses()

    if sdb:Get("ammoFraction") < 0.15 then
        return false
    end

    if marine:GetHealthFraction() < 0.2 then
        return false
    end

    return true
end

kValidate.HealByNearestArmory = function( bot, brain, marine, action )
    if not IsValid(action.armory) then
        return false
    end

    local s = brain:GetSenses()
    local ammoFrac = s:Get("ammoFraction")

    -- use GetHealthFraction to ignore armor (which isn't restored by an armory)
    if ammoFrac >= 0.925 and marine:GetHealthFraction() >= 0.98 then
        return false
    end

    return true
end

kValidate.Retreat = function( bot, brain, marine, action )
    local sdb = brain:GetSenses()
    local ammoFrac = sdb:Get("ammoFraction")

    if not IsValid(action.armory) then
        return false
    end

    -- even if healed most of the way, need to ensure we're rearmed
    return marine:GetHealthFraction() <= 0.6 or ammoFrac < 0.4
end

kValidate.DefendNearbyStructures = function( bot, brain, marine, action )
    if not IsValid(action.defendTarget) or not action.defendTarget:GetIsAlive() then
        return false
    end

    if brain.teamBrain:GetIsHomeLocation(action.defendTarget:GetLocationName()) and GetIsBarredFromHome(brain.teamBrain, marine) then
        return false
    end

    if marine:GetHealthFraction() < 0.2 then
        return false
    end

    return true
end

kValidate.BuildStructure = function( bot, brain, marine, action )
    -- cancel if the build target no longer exists or if others have snapped it up
    if not IsValid(action.target) or brain.teamBrain:GetNumOthersAssignedToEntity( marine, action.target:GetId() ) >= 2 then
        brain.teamBrain:UnassignPlayer(marine)
        return false
    end

    return true
end

kValidate.PlaceMines = function( bot, brain, marine, action )
    if not IsValid(action.structure) or not marine:GetWeaponInHUDSlot(4) then
        return false
    end

    return true
end

kValidate.GoToPing = function( bot, brain, marine, action )
    local sdb = brain:GetSenses()
    local ammoFrac = sdb:Get("ammoFraction")
    if marine:GetHealthScalar() > 0.2 and ammoFrac > 0.15 then
        return true
    end
    return false
end

kValidate.RepairPower = function( bot, brain, marine, action )
    if IsValid(action.powernode) and action.powernode:GetIsDisabled() then
        return true
    end
    return false
end

kValidate.BuyTechId = function( bot, brain, marine, action )
    if not IsValid(action.structure) then
        return false
    end

    if action.limit then
        return brain.teamBrain:GetNumOthersAssignedToEntity(marine, "tech-" .. action.buyId) < action.limit
    end

    return true
end

kValidate.BuyWeapons = function( bot, brain, marine, action )
--Clear out purchase goal if No applicable armory found. Because it was either recycled or destroyed. Thus our buy decision may no longer be valid
    if not IsValid(action.targetArmory) then
        brain.activeWeaponPurchaseTechId = nil
        return false
    end

    return brain.activeWeaponPurchaseTechId ~= nil
end

local kFollowMeMaxDist = 30
local kFollowMeMinHealth = 0.4

local function GetLiveFollowRequester( brain, marine )
    local request = brain.followMeRequest
    local requester = request and Shared.GetEntity(request.entId)
    if requester and Shared.GetTime() < request.expiry and requester:isa("Marine") and requester:GetIsAlive() and
            requester:GetTeamNumber() == marine:GetTeamNumber() and
            requester:GetOrigin():GetDistanceSquared(marine:GetOrigin()) < kFollowMeMaxDist * kFollowMeMaxDist then
        return requester
    end
    brain.followMeRequest = nil
end

function GetMarineFollowMeWeight()
    return GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.TakeTerritory ) + 0.9
end

kValidate.GuardNearestHuman = function( bot, brain, marine, action )
    local target = action.target

    if not IsValid(target) then
        brain:ResetGuardState()
        return false
    end

    -- a held goal is never re-scored, so request expiry and the Retreat/Heal health gate are enforced here
    if action.isFollowRequest and (GetLiveFollowRequester(brain, marine) ~= target or marine:GetHealthFraction() < kFollowMeMinHealth) then
        brain:ResetGuardState()
        return false
    end

    if target.GetIsAlive and not target:GetIsAlive() then
        brain:ResetGuardState()
        return false
    end

    if brain:GetSenses():Get("ammoFraction") <= 0.05 then
        return false
    end

    local dist = GetPhaseDistanceForMarine(marine, target, brain.lastGateId) --FIXME This is NOT checking dist, OR...not running often enough to do what's intended

    if dist > 30.0 then
        brain:ResetGuardState()
        return false -- cancel if the human is too far away
    end

    local numOthers = brain.teamBrain:GetNumOthersAssignedToEntity( marine, target:GetId() )
    if numOthers and numOthers >= 1 and not action.isFollowRequest then
    --someone else if guarding now, fail out
        brain:ResetGuardState()
        return false
    end

    --TODO Ideally check to ensure bot is within X _height_ of target (e.g. target didn't fall into Crevice, or climbed some weird geo crap)
    ----Not doing above will effectively "stall out" Guard Bots
    local currentPos = marine:GetOrigin()
    local targPosY = target:GetOrigin().y
    local curPosY = currentPos.y
    
    if dist <= 4.75 then
        --check if target is _not_ on nav-mesh and crouching, that's enough to say "yeah, they're in a vent. stop guarding"
        local closestPoint = Pathing.GetClosestPoint(target:GetOrigin())
        
        local groundPoint = Pathing.GetClosestPoint(currentPos)
        local maxDistOffPath = 0.65 --pulled from BotMotion
        local targetCrouching = false
        local delta = groundPoint - bot:GetMotion().lastMovedPos
        local roughNextPoint = currentPos + bot:GetMotion().currMoveDir * delta:GetLength()    

        if target.GetCrouching then
            targetCrouching = target:GetCrouching()
        end

        if targetCrouching and (closestPoint - roughNextPoint):GetLengthXZ() > maxDistOffPath and (groundPoint - currentPos):GetLengthXZ() > 0.1 then
            --Log(" GuardedHuman - Target left nav-mesh ")
            return false
        end

    elseif math.abs(curPosY - targPosY) > 8.5 then
    --Player has gone and done player things, out of valid guard-range now
        return false

    end

    return true
end

kValidate.FollowOrders = function( bot, brain, marine, action )

    return IsValid(action.order)
end

kValidate.AwaitEarlyResDrop = function( bot, brain, marine, action )
    local roundMinutesPassed = GetGameMinutesPassed()
    if roundMinutesPassed > action.limit then
        if not action.isEarly then
            brain.awaitResSkipId = action.resNode:GetId()
            brain.awaitResSkipUntil = Shared.GetTime() + kMarineAwaitResNodeSkipTime
        end
        return false
    end

    if action.resNode and action.resNode:GetAttached() then
        return false
    end

    if not action.isEarly then
        local location = action.resNode:GetLocationName()
        if not GetIsRoomDroppableOrCystOnly(location, marine:GetTeamNumber()) then
            return false
        end
    end

    return true
end

kValidate.PressureNaturals = function( bot, brain, marine, action )
    local sdb = brain:GetSenses()

    local ammoFraction = sdb:Get("ammoFraction")
    local healthFraction = marine:GetHealthFraction()

    -- Don't go pressuring naturals if we won't survive
    if ammoFraction < 0.2 or healthFraction < 0.4 or kHivePush.GetIsCalledAway(brain, marine) then
        return false
    end

    local teamBrain = brain.teamBrain
    if teamBrain.GetLane then
        local lane = teamBrain:GetLane(marine)
        if lane ~= action.lane or (lane and teamBrain:GetLaneRole(marine) ~= "push") or teamBrain:GetLaneReinforceTarget(marine) then
            return false
        end
    end

    return true
end

kValidate.SecureResPoint = function( bot, brain, marine, action )
    local teamBrain = brain.teamBrain
    if teamBrain:GetLane(marine) ~= action.lane or teamBrain:GetLaneRole(marine) ~= "hold" or teamBrain:GetLaneReinforceTarget(marine) then
        return false
    end

    if brain:GetSenses():Get("ammoFraction") < 0.2 or marine:GetHealthFraction() < 0.4 then
        return false
    end

    if kHivePush.GetIsCalledAway(brain, marine) then
        return false
    end

    local state = teamBrain:GetLaneRtState(action.location)
    return state ~= nil and state.owned == action.guard
end

kValidate.ReinforceLane = function( bot, brain, marine, action )
    if brain:GetSenses():Get("ammoFraction") < 0.2 or marine:GetHealthFraction() < 0.4 or kHivePush.GetIsCalledAway(brain, marine) then
        return false
    end

    local _, location = brain.teamBrain:GetLaneReinforceTarget(marine)
    return location == action.location
end

-------------------------------------------------
-- Objective Executors

kExec.FollowOrder = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecFollowOrder")

    local order = action.order

    brain.teamBrain:UnassignPlayer(marine)
    local target = Shared.GetEntity(order:GetParam())

    if target ~= nil then
    --Object contextual orders: Build Armory, Weld Node, Defend Marine, etc.

        if order:GetType() == kTechId.Attack then
            brain.teamBrain:AssignPlayerToEntity( marine, target:GetId() )
            PerformAttackEntity( marine:GetEyePos(), target, order:GetLocation(), bot, brain, move )

        --Build, AutoConstruct, Construct is a "Use" Order
        elseif GetIsUseOrder(order) then
            brain.teamBrain:AssignPlayerToEntity( marine, target:GetId() )
            if GetDistanceToTouch( marine:GetOrigin(), target, GetBotLocationHint(marine) ) > kDefaultUseRange then
                PerformMoveToUsePosition( marine, target, bot, brain, move )
            else
                PerformUse( marine, target, bot, brain , move )
            end
        elseif order:GetType() == kTechId.Weld or order:GetType() == kTechId.AutoWeld then
            SwitchToWelder(marine)

            brain.teamBrain:AssignPlayerToEntity( marine, target:GetId() )
            PerformUse( marine, target, bot, brain , move )

            local weapon = marine:GetActiveWeapon()

            if weapon and weapon:GetMapName() == Welder.kMapName then
                move.commands = AddMoveCommand(move.commands, Move.PrimaryAttack)
            end

        elseif order:GetType() == kTechId.Defend then
            if (marine:GetOrigin() - target:GetOrigin()):GetLength() > kMarineDefendOrderStandoff then
                PerformMove( marine:GetOrigin(), target:GetOrigin(), bot, brain, move )
            else
                kMarinePost.Hold( bot, brain, marine, move )
            end

        else
            PerformMove( marine:GetOrigin(), order:GetLocation(), bot, brain, move )

        end

    else
    --MoveTo, Defend world-point, etc.

        if order:GetType() == kTechId.Move then
            PerformMove( marine:GetOrigin(), order:GetLocation(), bot, brain, move )

        --TODO Add more specific Types (e.g. Attack, Defend, Etc.)

        else
        --Effectively an "Unknown Order" type
            --TODO Add debug-logging of unknown
            PerformMove( marine:GetOrigin(), order:GetLocation(), bot, brain, move )
        end

    end

    if marine:GetCurrentOrder() ~= order then
        -- Log("%s completed order %s", marine, order)
        return kPlayerObjectiveComplete
    end

end

kExec.RespondToThreats = function(move, bot, brain, marine, action)
    local memory = action.threat

    brain.teamBrain:UnassignPlayer(marine)
    brain.teamBrain:AssignPlayerToEntity(marine, action.key)

    PerformMove( marine:GetOrigin(), memory.lastSeenPos, bot, brain, move )

    --sprint to get there in time!
    move.commands = AddMoveCommand(move.commands, Move.MovementModifier)

    if marine:GetOrigin():GetDistance(memory.lastSeenPos) < 5 then
        return kPlayerObjectiveComplete
    end
end

kExec.TakeTerritory = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecTakeTerritory")

    brain.teamBrain:UnassignPlayer(marine)
    brain.teamBrain:AssignPlayerToEntity(marine, "assault-" .. action.threat.entId)

    if action.threat.btype == kMinimapBlipType.Hive then
        local dist = marine:GetOrigin():GetDistance(action.threatPos)
        if dist > kHivePush.stageMinDist and dist < kHivePush.stageMaxDist and
                not kHivePush.GetIsReleased(brain.teamBrain, marine, action.threat.entId) then
            kMarinePost.Hold( bot, brain, marine, move, action.threatPos )
            return
        end
    end

    PerformMove(marine:GetOrigin(), action.threatPos, bot, brain, move)

    if marine:GetOrigin():GetDistance(action.threatPos) < 6 then
        return kPlayerObjectiveComplete
    end

end

kExec.HealByNearestArmory = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecHealByNearestArmory")

    local armory = action.armory

    local touchDist = GetDistanceToTouch( marine:GetEyePos(), armory, GetBotLocationHint(marine) )
    if touchDist < 1.55 then
        bot:GetMotion():SetDesiredViewTarget( armory:GetEngagementPoint() )
        bot:GetMotion():SetDesiredMoveTarget( nil )
    else
        --TODO Ideally, read orientation of armory, and find "empty NSEW slot", this would need to be done as we approach an armory, not after we're in Use range.
        PerformMove( marine:GetOrigin(), armory:GetEngagementPoint(), bot, brain, move )
    end

end

kExec.Retreat = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecRetreat")

    local armory = action.armory

    -- we are retreating, unassign ourselves from anything else, e.g. attack targets

    brain.teamBrain:UnassignPlayer(marine)

    local touchDist = GetDistanceToTouch( marine:GetEyePos(), armory, GetBotLocationHint(marine) )
    if touchDist > 1.35 then                            
        PerformMoveToUsePosition( marine, armory, bot, brain, move )
    else
        return kPlayerObjectiveComplete
    end

end

kExec.RepairPower = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecRepairPower")

    local powernode = action.powernode

    brain.teamBrain:UnassignPlayer(marine)
    brain.teamBrain:AssignPlayerToEntity( marine, powernode:GetId() )

    PerformUse(marine, powernode, bot, brain, move)

    if not action.powernode:GetIsDisabled() then
        return kPlayerObjectiveComplete
    end
end

kExec.PlaceMines = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecPlaceMines")

    brain.teamBrain:UnassignPlayer(marine)
    brain.teamBrain:AssignPlayerToEntity( marine, action.key )

    SwitchToMine(marine)

    if marine:GetOrigin():GetDistance( action.pos ) > kDefaultUseRange then
        PerformMove( marine:GetOrigin(), action.pos, bot, brain, move )

    else
        -- jitter position in case we can't drop a mine directly on the point anyways
        -- local pos = action.pos + Vector(math.random() - 0.5, 0, math.random() - 0.5)
        -- pos = Pathing.GetClosestPoint(pos)

        bot:GetMotion():SetDesiredMoveTarget( nil )
        bot:GetMotion():SetDesiredViewTarget( action.pos )

        move.commands = AddMoveCommand( move.commands, Move.PrimaryAttack )

        local mines = marine:GetWeaponInHUDSlot(4)

        -- if we can't place, ignore
        if not mines or not select(3, mines:GetPositionForStructure(marine)) then
            return kPlayerObjectiveComplete
        end
    end

end

kExec.BuyWeapons = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecBuyWeapons")

    local targetArmory = action.targetArmory

    -- Since player "use" process does a trace, using a "eyepos" to "touch" direct calculation
    -- will be slightly larger, which can get bots stuck.
    -- Instead we use origin to avoid bloating the distance returned.
    local touchDist = GetDistanceToTouch( marine, targetArmory )
    if touchDist >= targetArmory:GetUseMaxRange() and marine:GetOrigin():GetDistance(targetArmory:GetOrigin()) >= Armory.kResupplyUseRange then

        if brain.debug then 
            DebugPrint("going towards armory at %s", ToString(targetArmory:GetEngagementPoint())) 
        end

        PerformMoveToUsePosition( marine, targetArmory, bot, brain, move )

    else

        bot:GetMotion():SetDesiredViewTarget( targetArmory:GetEngagementPoint() )
        bot:GetMotion():SetDesiredMoveTarget( nil )
        if brain.activeWeaponPurchaseTechId ~= nil then
            -- Log("Marine-%s Attempting to Buy [%s]", marine:GetId(), kTechId[brain.activeWeaponPurchaseTechId])  --string version
        end
        marine:ProcessBuyAction({ brain.activeWeaponPurchaseTechId })
        brain.activeWeaponPurchaseTechId = nil

    end

end

--WARNING: Tuned values! Changing below will very likely yield undesired "wiggle/jitter" behavior from Guarding bot
local kGuardDesiredDistanceMin = 3.85
local kGuardDesiredDistanceMax = 5
local kGuardCrouchApproachTime = 3
local gs_B = 0.02  --dampening coefficient. Larger value increase dampening (thus come to rest faster)
local gs_K = 2   --spring tightness, higher means tension increases at greater rate (i.e. Guard moves more often)
local gs_D = kGuardDesiredDistanceMax
local gs_MoveThreshold = 15

kValidate.SquadUp = function( bot, brain, marine, action )
    if kHivePush.GetIsCalledAway(brain, marine) then
        return false
    end

    local target = action.target
    action.timeStarted = action.timeStarted or Shared.GetTime()

    local ok = IsValid(target) and target:GetIsAlive()

    -- a held goal is never re-scored, so bail out for Retreat and the armory top-up, and on a chase that goes nowhere
    if ok and (marine:GetHealthFraction() < 0.4 or brain:GetSenses():Get("ammoFraction") < 0.2 or
            Shared.GetTime() - action.timeStarted > kMarineSquadTimeout) then
        ok = false
    end

    if ok then
        local dist = (marine:GetOrigin() - target:GetOrigin()):GetLength()
        ok = dist > kMarineSquadJoinDist and dist <= kMarineSquadSearchDist
    end

    -- a joined pair that drifts apart chased each other back and forth; roam a while before the next squad-up
    if not ok then
        brain.timeSquadUpEnd = Shared.GetTime()
    end
    return ok
end

kExec.SquadUp = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecSquadUp")
    SwitchToPrimary(marine)
    PerformMove( marine:GetOrigin(), action.target:GetOrigin(), bot, brain, move )
end

-- a held goal is never re-scored, so the escort has to release the welder for Retreat itself
kValidate.EscortExo = function( bot, brain, marine, action )
    if marine:GetHealthFraction() < 0.4 then
        brain:ResetGuardState()
        return false
    end
    return kValidate.GuardNearestHuman( bot, brain, marine, action )
end

kExec.GuardNearestHuman = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecGuardNearestHuman")

    local target = action.target                    
    local time = Shared.GetTime()
    local targetId = target:GetId()
    local diffTargetThanLast = false

    if brain.lastGuardEntId == Entity.invalidId or brain.lastGuardEntId ~= targetId then
    --reset guard internals
        brain:ResetGuardState()
        brain.lastGuardEntId = targetId
        diffTargetThanLast = true
    end

    SwitchToPrimary(marine)

    if not brain.teamBrain:GetIsAssignedToEntity( marine, targetId ) then
        brain.teamBrain:UnassignPlayer(marine)
        brain.teamBrain:AssignPlayerToEntity( marine, targetId )
    end

    local isCrouching = false
    local isJumping = false

    --Note: "press" and "release" of these keys are handled in MarineBrain:Update()
    if target.GetCrouching and target:GetCrouching() then 
    --McG: note, we intentionally do not check touchDist here, because not making sound takes precedence
        isCrouching = true

        brain.lastGuardStateMimicTime = time
        brain.lastGuardStateMimicKey = Move.Crouch

        if brain.timeTargetCrouchStart == 0 then
            brain.timeTargetCrouchStart = time
        end

    elseif target.GetIsSprinting and target:GetIsSprinting() then 
        brain.lastGuardStateMimicTime = time
        brain.lastGuardStateMimicKey = Move.MovementModifier

    elseif target.GetIsJumping and target:GetIsJumping() then
        isJumping = true

    end

    if not isCrouching then
        brain.timeTargetCrouchStart = 0
    end

    --Note: we have to use walk-dist, so it'll utilize PGs
    local marineOrg = marine:GetOrigin()
    local targDist = GetBotWalkDistance( marineOrg, target, nil, GetBotLocationHint(marine) )
    local targetVel = target:GetVelocity():GetLengthXZ()

    --shape desired distance based on Sneak active
    local desiredDist = 
        brain.lastGuardStateMimicKey == Move.Crouch and
        math.floor(gs_D * 0.5) or
        gs_D

    local crouchApproach = false
    if targetVel == 0 and isCrouching and brain.timeTargetCrouchStart + kGuardCrouchApproachTime < time and targDist > desiredDist then
    --Note: below distance is a bit misleading, because it's going to be filtered/constrained by the Nav-Mesh verts. The bot is going to move to
    -- the closets nav-mesh vert within said distance. Therefore, this distance WILL be variable per map, and location in maps. Impossible to fix.
        desiredDist = 2.075  --get in range for boost
        crouchApproach = true
    end

    --TODO Add Flashlight mimic (e.g. if the player turns theirs off, we should turn the Bot's off, when in Guard-state)

    local desiredDistMin = isCrouching and targetVel == 0 and kGuardDesiredDistanceMin * 0.75 or kGuardDesiredDistanceMin
    local inDesiredGuardDist = targDist < desiredDist and targDist > desiredDistMin

    --simple virtual "spring" binding Target with Guard
    local gs_relV = marine:GetVelocity():GetLength() - target:GetVelocity():GetLength()
    local gs_T = Vector()
    VectorCopy(marineOrg, gs_T)
    VectorSetLength( gs_T, desiredDist ) --displacement

    -- Ultra simple spring model with dampening: F = -k( (|x| - d) * ( x / |x| ) ) - bv
    local gs_Fn = -gs_K * ( ( targDist - desiredDist ) * ( gs_T / targDist ) ) - (gs_B * gs_relV)
    local gs_F = gs_Fn:GetLengthSquared()
    
    local withinMaxDr = desiredDist * 0.75
    local insideRange = withinMaxDr > desiredDistMin + 0.125 and withinMaxDr or desiredDist
    local closeRangeSpringThresh = 500

    if targDist > insideRange or crouchApproach then
    --only move when our "spring" is in 'tension', but only do so when withing a "move" value

        local moveThresh = isCrouching and gs_MoveThreshold * 0.5 or gs_MoveThreshold
        local guardMinRange = desiredDistMin - 0.15

        if gs_F > moveThresh and targetVel > 0 and targDist > guardMinRange and gs_F < closeRangeSpringThresh then
            PerformMove( marineOrg, target:GetEngagementPoint(), bot, brain, move, false, brain.lastGuardStateMimicKey == Move.MovementModifier )
            
        elseif (targetVel == 0 and gs_F > moveThresh and targDist > guardMinRange and gs_F < closeRangeSpringThresh) or (crouchApproach and targDist > desiredDist) then
        --yes, this is dumb, but we need both _explicit_ conditions for Bot to break-out of "wobble" scenarios
            PerformMove( marineOrg, target:GetEngagementPoint(), bot, brain, move, false, brain.lastGuardStateMimicKey == Move.MovementModifier )

        elseif gs_F < 1.1 or targetVel < 1 then
            bot:GetMotion():SetDesiredMoveTarget( nil )

        end

    elseif targDist < 1.55 and not isCrouching and targDist > 1.105 and not isJumping then 
    --Marine bots are true bros...they help boost into vents. Thanks bot BRAH!
        local avoidGoal = nil
        local targViewAngCoords = target:GetViewAngles():GetCoords()
        local marineViewAngCoords = marine:GetViewAngles():GetCoords()
        local forTarget_MarineInView = IsPointInCone( marineOrg, target:GetEyePos(), targViewAngCoords.zAxis, math.rad(42) )
        local forMarine_TargetInView = IsPointInCone( target:GetOrigin(), marine:GetEyePos(), marineViewAngCoords.zAxis, math.rad(75) )

        local targetWep = target:GetActiveWeapon()
        local marineArmor = marine:GetArmorScalar()
        local forTarget_WelderActive = targetWep and targetWep:GetMapName() == Welder.kMapName and targetWep.welding ~= nil and targetWep.welding == true

        if forTarget_MarineInView and forMarine_TargetInView then
        --Target is looking at us, and we're also facing target
            avoidGoal = marineOrg + marineViewAngCoords.zAxis * -28
            --avoidGoal = avoidGoal + marineViewAngCoords.xAxis * ( 28 * (math.random(0,1) < 0.5 and -1 or 1) )

        elseif not forMarine_TargetInView and forTarget_MarineInView then
        --Target is looking at us and we're not facing target, move forward
            avoidGoal = marineOrg + targViewAngCoords.zAxis * 12

        else
        --Note: Try move behind to target, but this will sometimes Bot will cross over player's view
            avoidGoal = target:GetOrigin() + targViewAngCoords.zAxis * -18
            
        end
        
        if forTarget_WelderActive and marineArmor < 1 then
            avoidGoal = nil
        end

        --constrain to nav-mesh...don't want people pushing a FRIENDLY bot off a ledge...
        --they do that well enough on their own, thank you.
        if avoidGoal ~= nil then
            avoidGoal = Pathing.GetClosestPoint( avoidGoal )
        end
        
        bot:GetMotion():SetDesiredMoveTarget( avoidGoal )
        
    else

        --TODO Read Location gateways, and look at them, most of the time...
        
        if targDist > desiredDistMin - 0.25 then
        --Only randomly look around when player away from us, otherwise we may suddenly
        --change our look at, thus the close-avoid behavior

            bot:GetMotion():SetDesiredMoveTarget( nil )

            if brain.lastGuardLookAroundTime + 3 + math.random() * 3.5 < time then
                brain.lastGuardLookAroundTime = time

                local viewTarget = GetRandomDirXZ()
                viewTarget.y = 0 --math.random(-0.03, 0.035)
                viewTarget:Normalize()

                brain.lastGuardRandLookTarget = marine:GetEyePos() + viewTarget * 30
            end

            if brain.lastGuardRandLookTarget then
                bot:GetMotion():SetDesiredViewTarget(brain.lastGuardRandLookTarget)

            end

        end

        --Only play so often, but never play more than once for the same player, nor when that player is trying to be sneaky
        if brain.lastGuardStateMimicKey ~= Move.Crouch and diffTargetThanLast and brain.lastCoveringAlertTime == 0 then
        --Notify the player we're guarding them. Also, don't do so if the player is crouching (sneaking)
            CreateVoiceMessage( marine, kVoiceId.MarineCovering )
            brain.lastCoveringAlertTime = time
        end

    end

end

kExec.GotoCommPing = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecGotoCommPing")

    local kHoldDist = 5
    local kHoldTime = 20
    local kMaxWalkTime = 60

    local pingPos = action.pingPos
    local now = Shared.GetTime()
    local db = brain:GetSenses()

    -- the ping position sense traces, once a second is plenty; its height varies with the floor it hits
    if (action.pingCheckTime or 0) + 1 <= now then
        action.pingCheckTime = now
        local current = db:Get("comPingPosition")
        if not current or (current - pingPos):GetLengthXZ() > kHoldDist then
            return kPlayerObjectiveComplete
        end
    end

    if (marine:GetOrigin() - pingPos):GetLengthXZ() >= kHoldDist then
        -- repeated siege pings never expire, so a spot that cannot be reached is left alone for a while
        action.walkStart = action.walkStart or now
        if action.walkStart + kMaxWalkTime < now then
            brain.abandonedPingPos = pingPos
            brain.abandonedPingTime = now
            return kPlayerObjectiveComplete
        end
        PerformMove( marine:GetOrigin(), pingPos, bot, brain, move )
        return
    end

    -- completing on arrival lets the next goal walk each marine off a rally alone; the hold still ends
    -- often enough for the scorer to send him to heal or shop
    kMarinePost.Hold( bot, brain, marine, move )

    action.holdStart = action.holdStart or now
    local elapsed = db:Get("comPingElapsed")
    if action.holdStart + kHoldTime < now or not elapsed or elapsed >= kMarinePingLifeTime
            or marine:GetHealthFraction() < 0.5 or db:Get("ammoFraction") < 0.3 then
        return kPlayerObjectiveComplete
    end
end

local function GetHasPingPartner(brain, marine)
    local now = Shared.GetTime()
    if (brain.pingPartnerCheckTime or 0) + 1 > now then
        return brain.hasPingPartner
    end
    brain.pingPartnerCheckTime = now
    brain.hasPingPartner = false
    for _, other in ipairs(GetEntitiesAliveForTeamWithinRange("Player", marine:GetTeamNumber(), marine:GetOrigin(), kMarinePushGroupRange)) do
        if other ~= marine and not other:isa("Commander") then
            brain.hasPingPartner = true
            break
        end
    end
    return brain.hasPingPartner
end

kExec.DefendNearbyStructures = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecDefendNearbyStructures")

    local defendTarget = action.defendTarget

    local kCloseEnoughRange = kInfestationRadius -- This should also be close enough to "check" the structure for lifeforms
    local walkDistance = GetBotWalkDistance(defendTarget, marine)
    local now = Shared.GetTime()

    if walkDistance < kCloseEnoughRange then
        brain.defendStructureCorrodedIds[defendTarget:GetId()] = now
        return kPlayerObjectiveComplete
    end

    -- Someone else has completed this action
    if (brain.defendStructureCorrodedIds[defendTarget:GetId()] or 0) + 5 > now then
        return kPlayerObjectiveComplete
    end

    PerformMove(marine:GetOrigin(), defendTarget:GetOrigin(), bot, brain, move)

end

kExec.BuildStructure = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecBuildStructure")

    brain.teamBrain:UnassignPlayer(marine)

    local target = action.target
    if target:GetIsBuilt() then
        return kPlayerObjectiveComplete
    end

    brain.teamBrain:AssignPlayerToEntity( marine, action.key )

    PerformMove( marine:GetOrigin(), target:GetOrigin(), bot, brain, move )

    --BOT-TODO Improve, this is too generic/dry (no, not "Beige-Flavor text", but something better that this)
    --BOT-FIXME Need to properly format the names ...some MapName value has _ instead if spaces, and all are lowercased
    local chatMsg = ( "I'll build the " .. target:GetMapName() .. " in " .. target:GetLocationName() )

    bot:SendTeamMessage(chatMsg, 120)

    if marine:GetOrigin():GetDistance(target:GetOrigin()) < 5 then
        return kPlayerObjectiveComplete
    end

end

kExec.BuyTechId = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecBuyTechId")

    local structure = action.structure

    brain.teamBrain:AssignPlayerToEntity(marine, "tech-" .. action.buyId)

    -- Since player "use" process does a trace, using a "eyepos" to "touch" direct calculation
    -- will be slightly larger, which can get bots stuck.
    -- Instead we use origin to avoid bloating the distance returned.
    local touchDist = GetDistanceToTouch( marine, structure )
    if touchDist > structure:GetUseMaxRange() then
        PerformMoveToUsePosition( marine, structure, bot, brain, move )
    else

        local buyId = action.buyId

        brain.buyTargetId = nil
        bot:GetMotion():SetDesiredViewTarget( structure:GetEngagementPoint() )
        bot:GetMotion():SetDesiredMoveTarget( nil )
        
        -- Log("[%s] Attempting to Buy [%s]", marine, kTechId[buyId])  --string version
        marine:ProcessBuyAction({ buyId })
        SwitchToPrimary(marine)

        -- this is a hack because you can't buy an exo if there's a jetpack at your feet
        -- bot:GetMotion():SetDesiredMoveTarget( structure:GetEngagementPoint() )

        -- Allow rate-limiting mine purchases
        if action.updateKey then
            brain[action.updateKey] = Shared.GetTime()
        end

        return kPlayerObjectiveComplete

    end

end

local function PerformAwaitResDrop(move, bot, brain, marine, awaitableResNode, threatGatewayPos, clearCysts)

    local cyst, cystDist
    if clearCysts and brain:GetSenses():Get("ammoFraction") > 0 then
        -- the same room set the drop rule counts, not a radius around the node
        local group = GetLocationContention():GetLocationGroup(awaitableResNode:GetLocationName())
        local origin = marine:GetOrigin()
        for _, id in ipairs(group:GetStructuresForTeamType(kTeam2Type)) do
            local c = Shared.GetEntity(id)
            if c and c:isa("Cyst") and c:GetIsAlive() and c:GetIsSighted() then
                local dist = c:GetOrigin():GetDistance(origin)
                if not cystDist or dist < cystDist then
                    cystDist = dist
                    cyst = c
                end
            end
        end
    end

    if cyst then

        SwitchToPrimary(marine)
        if cystDist > GetEffectiveRangeForWeapon(marine) then
            PerformMove( marine:GetOrigin(), cyst:GetOrigin(), bot, brain, move )
        else
            PerformAttackStructure( marine:GetEyePos(), cyst, cyst:GetOrigin(), bot, brain, move )
        end

    elseif GetBotWalkDistance(marine, awaitableResNode) < 6 then

        local time = Shared.GetTime()

        if brain.lastCommanderRequestTime + brain.kCommanderRequestRateTime < time then
            if math.random(0,1) < 0.5 then
                CreateVoiceMessage( marine, kVoiceId.MarineRequestStructure )
                brain.lastCommanderRequestTime = time + 0.25 + math.random() * 1.25 --cheese, but adds variance
            end
        end

        kMarinePost.Hold( bot, brain, marine, move, threatGatewayPos )

        return true

    else
        PerformMove( marine:GetOrigin() , awaitableResNode:GetOrigin(), bot, brain, move)
    end

end

kExec.AwaitEarlyResPlacement = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecAwaitEarlyResPlacement")

    brain.teamBrain:AssignPlayerToEntity( marine, action.resNode:GetId() )

    PerformAwaitResDrop(move, bot, brain, marine, action.resNode, action.threatGatewayPos, not action.isEarly)

end

-- off infestation a harvester bleeds 2%/s on its own, so the cyst under it is worth more than the harvester
local function GetHarvesterFeedCyst(harvester, bot)

    if not harvester:GetIsAlive() or harvester:GetHealthScalar() < 0.3 then
        return nil
    end

    local teamNumber = harvester:GetTeamNumber()
    local origin = harvester:GetOrigin()
    for _, hive in ipairs(GetEntitiesForTeamWithinRange("Hive", teamNumber, origin, kHiveInfestationRadius)) do
        if hive:GetIsAlive() then
            return nil
        end
    end

    local best, bestDist
    for _, cyst in ipairs(GetEntitiesForTeamWithinRange("Cyst", teamNumber, origin, kInfestationRadius)) do
        if cyst:GetIsAlive() and cyst:GetIsSighted() and bot:GetBotCanSeeTarget(cyst) then
            local dist = cyst:GetOrigin():GetDistanceSquared(origin)
            if not bestDist or dist < bestDist then
                bestDist = dist
                best = cyst
            end
        end
    end

    return best

end

-- a human, or another pusher of the same lane, close enough to fight alongside
local function GetHasPushPartner(teamBrain, marine, action)
    local now = Shared.GetTime()
    if (action.partnerCheckTime or 0) + 1 > now then
        return action.hasPartner
    end
    action.partnerCheckTime = now
    action.hasPartner = false

    for _, other in ipairs(GetEntitiesAliveForTeamWithinRange("Player", marine:GetTeamNumber(), marine:GetOrigin(), kMarinePushGroupRange)) do
        if other ~= marine and not other:isa("Commander") and
                (GetIsActiveHuman(other, kMarineBuddyHumanAFKTime) or
                 other:GetIsVirtual() and teamBrain:GetLane(other) == action.lane and teamBrain:GetLaneRole(other) == "push") then
            action.hasPartner = true
            break
        end
    end

    return action.hasPartner
end

local function GetIsLifeformSeenAt(teamBrain, locName, enemyTeam)
    local now = Shared.GetTime()
    for _, mem in ipairs(teamBrain:GetMemoriesAtLocation(locName, enemyTeam)) do
        if mem.btype >= kMinimapBlipType.Skulk and mem.btype <= kMinimapBlipType.Gorge
                and now - mem.lastSeenTime < kMarineSoloPushThreatAge then
            return true
        end
    end
    return false
end

kExec.PressureNaturals = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecPressureNaturals")

    local threatPos = action.threatGatewayPos or action.position
    local position = action.position

    brain.teamBrain:AssignPlayerToEntity(marine, "assault-" .. action.location)

    -- the point of the trip: rig rounds showed marines idling at the gateway while the harvester lived
    if marine:GetLocationName() == action.location then
        local harvester = GetNearest(marine:GetOrigin(), "Harvester", GetEnemyTeamNumber(marine:GetTeamNumber()),
            function(h) return h:GetIsAlive() and h:GetLocationName() == action.location end)
        if harvester then
            local cyst = GetHarvesterFeedCyst(harvester, bot)
            if cyst then
                PerformAttackStructure( marine:GetEyePos(), cyst, cyst:GetOrigin(), bot, brain, move )
            else
                PerformAttackEntity( marine:GetEyePos(), harvester, harvester:GetOrigin(), bot, brain, move )
            end
            return
        end
    end

    if action.stagePos and marine:GetLocationName() ~= action.location and not GetHasPushPartner(brain.teamBrain, marine, action) then

        if marine:GetOrigin():GetDistance(action.stagePos) > kMarineSecureStandDist then
            PerformMove( marine:GetOrigin(), action.stagePos, bot, brain, move )
        else
            kMarinePost.Hold( bot, brain, marine, move, threatPos )

            local now = Shared.GetTime()
            action.stageStart = action.stageStart or now
            if action.stageStart + kMarinePushStageTimeout < now then
                brain.soloPushAllowedUntil = now + kMarineSoloPushWindow
                return kPlayerObjectiveComplete
            end
        end
        return

    end

    if marine:GetLocationName() == action.location and marine:GetOrigin():GetDistance(threatPos) < 18.0 then

        kMarinePost.Hold( bot, brain, marine, move, threatPos )

        local now = Shared.GetTime()

    --TODO Try selecting random point around RT (on mesh ofc), and reselect it every X time...this should not impact idle timer
    --e.g. Like "patroling" area
        if not action.idleStart then

            action.idleStart = now

        elseif action.idleStart + 15 < now then
        --wait a short duration for any hostiles to come through or for any structures to be dropped, etc.

            CreateVoiceMessage( marine, kVoiceId.MarineTaunt ) -- for fun
            return kPlayerObjectiveComplete

        end

    elseif marine:GetLocationName() == action.location then
    -- move closer to the gateway we think hostiles will be coming through

        PerformMove( marine:GetOrigin(), threatPos, bot, brain, move )

    else

        PerformMove( marine:GetOrigin(), position, bot, brain, move )

    end

end

kExec.SecureResPoint = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecSecureResPoint")

    local teamBrain = brain.teamBrain
    teamBrain:AssignPlayerToEntity( marine, "secure-" .. action.location )

    local state = teamBrain:GetLaneRtState(action.location)
    if not state then
        return kPlayerObjectiveComplete
    end

    local harvester = state.enemyId and Shared.GetEntity(state.enemyId)
    if harvester and harvester:GetIsAlive() then
        if marine:GetLocationName() == action.location then
            local cyst = GetHarvesterFeedCyst(harvester, bot)
            if cyst then
                PerformAttackStructure( marine:GetEyePos(), cyst, cyst:GetOrigin(), bot, brain, move )
            else
                PerformAttackEntity( marine:GetEyePos(), harvester, harvester:GetOrigin(), bot, brain, move )
            end
        else
            PerformMove( marine:GetOrigin(), harvester:GetOrigin(), bot, brain, move )
        end
        return
    end

    local extractor = state.buildingId and Shared.GetEntity(state.buildingId)
    if extractor then
        if marine:GetOrigin():GetDistance(extractor:GetOrigin()) > 10 then
            PerformMove( marine:GetOrigin(), extractor:GetOrigin(), bot, brain, move )
        else
            PerformUse( marine, extractor, bot, brain, move )
        end
        return
    end

    local anchorId
    if action.guard then
        anchorId = state.builtId
    else
        anchorId = state.emptyId
    end
    local anchor = anchorId and Shared.GetEntity(anchorId)
    if not anchor then
        return kPlayerObjectiveComplete
    end

    local inPlace = false
    if not action.guard then
        inPlace = PerformAwaitResDrop(move, bot, brain, marine, anchor, action.threatGatewayPos, true)
        if inPlace then
            teamBrain:SetResPointAwaited(anchorId)
        end
    elseif action.threatGatewayPos then
        local now = Shared.GetTime()
        if not action.patrolPos or now > action.patrolUntil
                or marine:GetOrigin():GetDistance(action.patrolPos) < kMarinePost.arriveDist then
            action.peeking = not action.peeking
            if action.peeking then
                local out = action.threatGatewayPos - anchor:GetOrigin()
                out.y = 0
                action.patrolPos = action.threatGatewayPos + GetNormalizedVector(out) * kMarinePost.peekDepth
            else
                action.patrolPos = anchor:GetOrigin()
            end
            action.patrolUntil = now + kMarinePost.legTime
        end
        PerformMove( marine:GetOrigin(), action.patrolPos, bot, brain, move )
        inPlace = marine:GetLocationName() == action.location
    elseif GetBotWalkDistance(marine, anchor) < kMarineSecureStandDist then
        kMarinePost.Hold( bot, brain, marine, move )
        inPlace = true
    else
        PerformMove( marine:GetOrigin(), anchor:GetOrigin(), bot, brain, move )
    end

    if inPlace then
        local now = Shared.GetTime()
        action.inPlaceTime = action.inPlaceTime or now
        if action.inPlaceTime + (action.guard and kMarineSecureGuardTime or kMarineSecureWaitTime) < now then
            if not action.guard then
                teamBrain:SkipLaneRt(action.location, kMarineSecureSkipTime)
            end
            return kPlayerObjectiveComplete
        end
    end

end

kExec.ReinforceLane = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecReinforceLane")

    if marine:GetOrigin():GetDistance(action.position) > kMarineSecureStandDist then
        PerformMove( marine:GetOrigin(), action.position, bot, brain, move )
    else
        kMarinePost.Hold( bot, brain, marine, move, action.lookPos )
    end

end

-- an active human, or a bot of the same lane, close enough to walk out with
local function GetHasLaneBuddy(brain, marine, lane)
    local now = Shared.GetTime()
    if (brain.buddyCheckTime or 0) + 1 > now then
        return brain.hasLaneBuddy
    end
    brain.buddyCheckTime = now
    brain.hasLaneBuddy = false

    for _, other in ipairs(GetEntitiesAliveForTeamWithinRange("Player", marine:GetTeamNumber(), marine:GetOrigin(), kMarinePushGroupRange)) do
        if other ~= marine and not other:isa("Commander") then
            local isBuddy
            if other:GetIsVirtual() then
                isBuddy = brain.teamBrain:GetLane(other) == lane
            else
                isBuddy = other:GetAFKTime() < kMarineBuddyHumanAFKTime
            end
            if isBuddy then
                brain.hasLaneBuddy = true
                break
            end
        end
    end

    return brain.hasLaneBuddy
end

-- the wait needs a spot off the spawn pad, where a standing marine would block the infantry portal
local function GetBuddyWaitArmory(brain)
    local armoryData = brain:GetSenses():Get("nearestArmory")
    local armory = armoryData and armoryData.armory
    if armory and brain.teamBrain:GetIsHomeLocation(armory:GetLocationName()) then
        return armory, armoryData.distance
    end
end

local function GetShouldAwaitLaneBuddy(brain, marine, lane)
    return Shared.GetTime() <= brain.buddyWaitUntil
        and brain.teamBrain:GetIsHomeLocation(marine:GetLocationName())
        and marine:GetTeam():GetTotalInRespawnQueue() > 0
        and GetBuddyWaitArmory(brain) ~= nil
        and not GetHasLaneBuddy(brain, marine, lane)
end

kValidate.AwaitLaneBuddy = function( bot, brain, marine, action )
    return GetShouldAwaitLaneBuddy(brain, marine, action.lane) and not kHivePush.GetIsCalledAway(brain, marine)
end

kExec.AwaitLaneBuddy = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecAwaitLaneBuddy")

    local armory, distance = GetBuddyWaitArmory(brain)
    if armory and distance > kMarineBuddyStandDist then
        PerformMove( marine:GetOrigin(), armory:GetOrigin(), bot, brain, move )
    else
        kMarinePost.Hold( bot, brain, marine, move )
    end

end


kMarineBrainObjectiveActions =
{
    
    function(bot, brain, marine)    --BOT-TODO Add FULL support for All possible Commander Issue-able orders!
    --McG: This action needs to have a LOT of thought put into it...we run the Risk of making Marine bots a BITCH to command effeciently if not done properly!
        PROFILE("MarineBrain - FollowOrder") 

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.FollowOrders]
        local order = bot:GetPlayerOrder(marine)
        local teamBrain = bot.brain.teamBrain
        local weight = 0

        if order ~= nil then

            local targetId = order:GetParam()
            local target = Shared.GetEntity(targetId)

            weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.FollowOrders )

            if target ~= nil and GetIsUseOrder(order) then

                -- Because construct orders are often given by the auto-system, do not necessarily obey them -- Load-balance them
                local numOthers = teamBrain:GetNumOthersAssignedToEntity( marine, targetId )

                if (numOthers ~= nil and numOthers > 1) or order:GetType() == kTechId.AutoConstruct then
                -- There is already a construct action, this could override intended behavior
                    weight = 0
                end

            end

        end
        
        return
        {
            name = name,
            weight = weight,
            fastUpdate = true,  --TODO Review if this is needed, filter by Order-Attack, or similar
            order = order,
            validate = kValidate.FollowOrders,
            perform = kExec.FollowOrder
        }
    end, -- FOLLOW ORDERS (Attack/Build/Move)

    function(bot, brain, marine)
        PROFILE("MarineBrain - RespondToThreats")

        local name = "RespondToThreats"
        local weight = 0.0

        local highestThreat = brain:GetSenses():Get("highestThreat")
        local memory = highestThreat.memory
        local threat = highestThreat.threat
        local key = nil

        if memory and GetIsTooSpentToRespond(brain, marine) then
            memory = nil
        end

        if memory then
            -- assume if we have a high threat value it's something very important (e.g. upgrade chamber)
            -- and we should respond to it *immediately*
            if threat > kMarineImmediateThreatThreshold then
                weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.RespondToThreat )
            elseif threat > 0.0 then
                weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.RespondToLowThreat )
            end

            key = "respond-" .. memory.entId
        end

        return
        {
            name = name,
            weight = weight,
            threat = memory,
            key = key,
            validate = kValidate.RespondToThreats,
            perform = kExec.RespondToThreats
        }

    end, -- RESPOND TO STRATEGIC THREATS

    function(bot, brain, marine) 
        PROFILE("MarineBrain - TakeTerritory")
        -- Log("MarineBrain - TakeTerritory")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.TakeTerritory]
        local teamBrain = GetTeamBrain(marine:GetTeamNumber())
        local sdb = brain:GetSenses()
        local structureThreat = nil
        local threat = nil
        local threatPos = nil
        local threatLoc = nil

        local weight = 0
        local mainAmmoFrac = sdb:Get("ammoFraction")

        --We need to check and filter some weapons, as they're drastically less effective against structures
        --HMGs are crap at structure damage, so don't waste ammo
        local primaryWep = marine:GetWeaponInHUDSlot(1)

        local validStructureAttack = primaryWep and primaryWep:GetMapName() ~= HeavyMachineGun.kMapName

        if mainAmmoFrac > 0.2 and marine:GetHealthFraction() > 0.2 then
            structureThreat = sdb:Get("biggestStructureThreat")

            if structureThreat and not validStructureAttack and structureThreat.memory.btype ~= kMinimapBlipType.TunnelEntrance then
                structureThreat = nil
            end
        end

        if structureThreat then

            threat = structureThreat.memory
            threatPos = structureThreat.memory.lastSeenPos
            threatLoc = structureThreat.memory.lastSeenLoc

            local numOthers = teamBrain:GetNumOthersAssignedToEntity(marine, "assault-" .. threat.entId)
            local numAssigned = teamBrain:GetNumOtherBotsWithGoalDetails(bot, name, "location", threatLoc)

            -- include bots assigned to PressureEnemyNaturals as well
            numAssigned = numAssigned + teamBrain:GetNumOthersAssignedToEntity(marine, "assault-" .. threatLoc)

            -- Prioritize buddying-up with another bot attacking this structure, even if we have to travel a ways
            local dist = structureThreat.distance * (numAssigned == 1 and 0.8 or 1.0)

            -- same limit as kValidate.TakeTerritory
            local maxOthers = kHivePush.GetMaxOthers(threat)
            if numOthers <= maxOthers and numAssigned <= maxOthers and dist <= kMarineTakeTerritoryRange then

                weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.TakeTerritory )

            end

        end

        return 
        {
            name = name,
            weight = weight,
            threat = threat,
            threatPos = threatPos,
            location = threatLoc,
            validate = kValidate.TakeTerritory,
            perform = kExec.TakeTerritory
        }
    end, -- MOVE TOWARDS BIGGEST STRUCTURE THREAT

    function(bot, brain, marine)
        PROFILE("MarineBrain - HealByNearestArmory")
        -- Log("MarineBrain - HealByNearestArmory")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.HealByNearestArmory]
        local sdb = brain:GetSenses()
        local hpFrac = marine:GetHealthFraction()
        local weight = 0

        local armoryData = sdb:Get("nearestArmory")

        local armory = armoryData and armoryData.armory or nil
        local armoryDist = armoryData and armoryData.distance or -1


        if hpFrac < 1 then

            --Don't do this if we're really far away from an armory
            if armory and armoryDist < 30 then
                weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.HealByNearestArmory )
                weight = weight + (1 - hpFrac)  --more urgent lower HP

                -- a short top-up beats heading out hurt, so outrank TakeTerritory
                if armoryDist < kMarineTopUpRange and hpFrac < kMarineTopUpHealth then
                    weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.TakeTerritory ) + 1
                end
            else
                weight = 0
            end

        --Bingo ammo, RTB
        elseif sdb:Get("ammoFraction") == 0 and armory then --don't check distance
            weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.HealByNearestArmory )
            --Need to significantly boot priority in this context, otherwise we'll never go fetch ammo
            weight = weight * kMarineBrainObjectiveActionTypesOrderScale

        end

        return
        {
            name = name,
            weight = weight,
            armory = armory,
            validate = kValidate.HealByNearestArmory,
            perform = kExec.HealByNearestArmory
        }
    end, -- HEAL AT NEARBY ARMORY

    function(bot, brain, marine)
        PROFILE("MarineBrain - Retreat")
        -- Log("MarineBrain - Retreat")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.Retreat]
        local sdb = brain:GetSenses()
        local weight = 0
        local armoryGoal = sdb:Get("nearestArmory")
        local armory
        local armoryDist
        local ammoFrac = sdb:Get("ammoFraction")
        
        if armoryGoal.armory ~= nil then

            local minFraction = math.min( marine:GetHealthFraction(), ammoFrac )
            armory = armoryGoal.armory
            armoryDist = armoryGoal.distance

            if armoryDist < 2.0 and minFraction < 0.8 then
            -- If we are pretty close to the armory, stay with it a bit longer to encourage full-healing, etc.
            -- so pretend our situation is more dire than it is
                minFraction = minFraction / 3.0
            end

            if minFraction <= 0.2 then
                weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.Retreat )

            elseif ammoFrac == 0 then
            --we're bingo ammo, always retreat
                weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.Retreat )

            end

        end

        return 
        { 
            name = name, 
            weight = weight,
            armory = armory,
            validate = kValidate.Retreat,
            perform = kExec.Retreat
        }
    end, -- RETREAT

    function( bot, brain, marine )
        PROFILE("MarineBrain - GotoCommPing")
        -- Log("MarineBrain - GotoCommPing")

        local name, weight = MarineObjectiveWeights:Get(kMarineBrainObjectiveTypes.GotoCommPing)
        local db = brain:GetSenses()

        local pingTime = db:Get("comPingElapsed")
        local pingPos

        -- Ranked above HealByNearestArmory and Retreat, so yield to them when hurt or low on ammo
        local ammoFrac = db:Get("ammoFraction")
        if marine:GetHealthFraction() < 0.5 or ammoFrac < 0.3 then
            return kNilAction
        end

        if pingTime ~= nil and pingTime < kMarinePingLifeTime then

            pingPos = db:Get("comPingPosition")

            if not pingPos then
            -- ping is invalid
                return kNilAction

            elseif brain.abandonedPingPos and Shared.GetTime() - brain.abandonedPingTime < kMarinePingAbandonTime
                    and (pingPos - brain.abandonedPingPos):GetLengthXZ() < 5 then
                return kNilAction

            end

            -- bot commander siege pings repeat every 20 s, so lone respawns would answer them one at a time
            local commander = marine:GetTeam():GetCommander()
            if commander and commander:GetIsVirtual() then
                local teamBrain = brain.teamBrain
                if teamBrain:GetLaneRole(marine) == "hold"
                        or teamBrain:GetNumOtherBotsWithGoal(bot, name) >= math.ceil(#teamBrain.teamBots / 2)
                        or marine:GetOrigin():GetDistance(pingPos) > kMarineBotPingSoloDist and not GetHasPingPartner(brain, marine) then
                    return kNilAction
                end
            end

        else
            return kNilAction
        end

        return 
        { 
            name = name, 
            weight = weight,
            pingPos = pingPos,
            validate = kValidate.GoToPing,
            perform = kExec.GotoCommPing
        }
    end, -- GOTO COMM PING

    function(bot, brain, marine)
        PROFILE("MarineBrain - DefendNearbyStructures")
        -- Log("MarineBrain - DefendNearbyStructures")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.DefendNearbyStructures]
        local weight = 0
        local defendTarget
        local marinePos = marine:GetOrigin()
        local kTimeCorrodedCheck = 10 -- Time to ignore alert after getting close enough to detect any possible lifeforms

        if not GetWarmupActive() then
            -- extractors sit in rooms no marine is standing in; in rig rounds 11 drops gave 21 extractor-minutes
            local teamBrain = marine:GetTeam().brain
            local homeBarred = GetIsBarredFromHome(teamBrain, marine)
            local nearStructuresDamaged = teamBrain:GetFilteredAlertsWithinRange(
                marinePos,
                kMarineDefendResTowerRange,
                function(alert)
                    -- Extractor.lua raises its own alert id; the structure id alone never matched an extractor
                    if alert.techId ~= kTechId.MarineAlertStructureUnderAttack and alert.techId ~= kTechId.MarineAlertExtractorUnderAttack then
                        return false
                    end
                    local ent = Shared.GetEntity(alert.entId)
                    if ent and homeBarred and teamBrain:GetIsHomeLocation(ent:GetLocationName()) then
                        return false
                    end
                    return (ent and ent:isa("ResourceTower")) or (marinePos - alert.pos):GetLength() <= kMarineDefendStructureRange
                end
            )

            local clearLastDefendTarget = false

            if #nearStructuresDamaged > 0 then

                --sort by distance to self
                table.sort( nearStructuresDamaged, 
                    function(a, b) 
                        return
                            GetBotWalkDistance(Shared.GetEntity(a.entId) or a.pos, marine)
                            <
                            GetBotWalkDistance(Shared.GetEntity(b.entId) or b.pos, marine)
                    end
                )

                local defendTargetEntId = nearStructuresDamaged[1].entId
                defendTarget = Shared.GetEntity(defendTargetEntId)

                if defendTarget then

                    local tNow = Shared.GetTime()
                    local applyWeight = false

                    local timeLastDiscoveredCorroded = brain.defendStructureCorrodedIds[defendTargetEntId]
                    local recentlyCheckedCorroded =
                            timeLastDiscoveredCorroded and
                            defendTarget.isCorroded and
                            (tNow - timeLastDiscoveredCorroded) <= kTimeCorrodedCheck

                    local responders = GetTeamBrain(marine:GetTeamNumber()):GetNumOtherBotsWithGoalDetails(bot, name, "defendTarget", defendTarget)

                    if not recentlyCheckedCorroded and responders < kMarineDefendResponders then
                        weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.DefendNearbyStructures )
                        weight = weight + (1 - defendTarget:GetHealthScalar())
                    end

                end
            end

        end

        --BOT-TODO This should issue a Defend order to self for Target! ...maybe not, as we'd need to expire the defend order
        --BOT-FIXME Need this action to "stick" until self is very close to target...otherwise, jitter

        return
        {
            name = name,
            weight = weight,
            -- fastUpdate = true,
            defendTarget = defendTarget,
            validate = kValidate.DefendNearbyStructures,
            perform = kExec.DefendNearbyStructures
        }

    end, --DEFEND NEARBY STRUCTURES

    function(bot, brain, marine)
        PROFILE("MarineBrain - BuildStructure")
        -- Log("MarineBrain - BuildStructure")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.BuildStructure]
        local sdb = brain:GetSenses()
        local weight = 0
        local key = nil

        local targetData = sdb:Get("nearestBuildable")
        local target = targetData and targetData.target or nil
        local dist = targetData and targetData.distance or 25000

        --distance limiter in order to prevent running clear across the goddamned map to build something
        --BOT-TODO: bots should calculate "most important" weight based on room-distance to individual buildable
        if target and dist < 150 then

            local targetId = target:GetId()
            local targetLoc = target:GetLocationName()

            key = "reserve-" .. targetId

            weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.BuildStructure )

            local numOthers = brain.teamBrain:GetNumOthersAssignedToEntity( marine, targetId )
            local numGoing = brain.teamBrain:GetNumOthersAssignedToEntity( marine, key )

            -- Log("[%s] build structure %s (%s), %d already assigned", marine, target, targetLoc, numOthers)

            --TODO Need to look at build % of targets (pre-sort step), and order based on closest to built, thus, more things finish faster

            --Don't return for structures in our main base, the next spawners will (hopefully) get it while they're there
            local isMainBase = ( not targetLoc or targetLoc == "" or targetLoc == brain.teamBrain.initialTechPointLoc )

            -- Don't go build if there are already people there building or multiple going
            if numOthers >= 1 or numGoing >= 2 or isMainBase then
                weight = 0
                target = nil
            end
        end

        return
        {
            name = name,
            weight = weight,
            target = target,
            key = key,
            validate = kValidate.BuildStructure,
            perform = kExec.BuildStructure
        }
    end, -- MOVE TO NEAREST BUILDABLE

    function(bot, brain, marine)
        PROFILE("MarineBrain - PlaceMines")
        -- Log("MarineBrain - PlaceMines")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.PlaceMines]
        local teamBrain = GetTeamBrain( marine:GetTeamNumber() )
        local weight = 0
        local key = nil

        local nearbyMemories = teamBrain:GetMemoriesAtLocation(marine:GetLocationName(), marine:GetTeamNumber())
        local numMines = 0
        local wantedMines = 0
        local bestWeight = 0
        local bestStructure = nil
        local bestPos = nil

        local hasMine = marine:GetWeaponInHUDSlot(4) ~= nil

        if not hasMine then
            return kNilAction
        end

        for _, mem in ipairs(nearbyMemories) do

            local t = mem.btype

            if t == kMinimapBlipType.Extractor or t == kMinimapBlipType.InfantryPortal or t == kMinimapBlipType.PhaseGate or t == kMinimapBlipType.Observatory then
                -- one mine for each structure and two for the gate (may not be placed on those structures specifically)
                wantedMines = wantedMines + (t == kMinimapBlipType.PhaseGate and 2 or 1)

                local numAssigned = teamBrain:GetNumAssignedToEntity("mine-" .. mem.entId)
                local sweight = kMinePriority[t]

                if sweight > bestWeight and numAssigned < 1 then
                    bestWeight = sweight
                    bestStructure = Shared.GetEntity(mem.entId)
                end
            end

            -- assume it's a mine
            if t == kMinimapBlipType.SensorBlip then
                numMines = numMines + 1
            end

        end

        -- hard cap how many mines we want in main base
        if marine:GetLocationName() == teamBrain.initialTechPointLoc then
            wantedMines = 2
        end

        if bestStructure and numMines < wantedMines then

            local ang = math.random() * math.pi * 2
            local kPlaceDist = bestStructure:GetExtents():GetLengthXZ() + 1.25

            local point = Vector(math.sin(ang) * kPlaceDist, 0, math.cos(ang) * kPlaceDist) + bestStructure:GetOrigin()
            bestPos = Pathing.GetClosestPoint(point)

            weight = GetMarineObjectiveBaselineWeight(kMarineBrainObjectiveTypes.PlaceMines)
            key = "mine-" .. bestStructure:GetId()
        else
            return kNilAction
        end

        return 
        {
            name = name, 
            weight = weight, 
            fastUpdate = true,
            structure = bestStructure,
            pos = bestPos,
            key = key,
            validate = kValidate.PlaceMines,
            perform = kExec.PlaceMines
        }

    end, -- PLACE MINES

    function(bot, brain, marine)
        PROFILE("MarineBrain - BuyWelder")
        -- Log("MarineBrain - BuyWelder")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.BuyWelder]
        local sdb = brain:GetSenses()
        local weight = 0
        local armoryData = sdb:Get("nearestArmory")
        local armory = armoryData.armory
        local armoryDist = armoryData.distance
        local resources = marine:GetResources()
        
        if not sdb:Get("welder") and (armory and armory:GetIsBuilt()) then
            if armoryDist < 50 and resources >= LookupTechData(kTechId.Welder, kTechDataCostKey) then
                weight = GetMarineShopWeight( kMarineBrainObjectiveTypes.BuyWelder, armoryDist, marine )
            end
        end
        
        return 
        { 
            name = name, 
            weight = weight,
            structure = armory,
            buyId = kTechId.Welder,
            validate = kValidate.BuyTechId,
            perform = kExec.BuyTechId
        }

    end, -- PURCHASE WELDER

    function(bot, brain, marine)
        PROFILE("MarineBrain - BuyExo")
        -- Log("MarineBrain - BuyExo")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.BuyExo]
        local sdb = brain:GetSenses()

        local teamNumber = marine:GetTeamNumber()
        local techTree = GetTechTree(teamNumber)

        if not techTree:GetHasTech(kTechId.ExosuitPrototypeLab, true) then
            return kNilAction
        end

        local weight = 0.0
        local resources = marine:GetResources()

        local globalBuyCapRatio = 1/3 -- How many exos are allowed (minigun or railgun) on the team at a time.
        local exoRailgunRatio = 1/3 -- How many railguns are allowed of the global cap
        local exoCounts = sdb:Get("exoCounts")

        local totalPlayers = GetGamerules():GetTeam(teamNumber):GetNumPlayers()
        local totalExosAllowed = math.floor(totalPlayers * globalBuyCapRatio)
        local totalRailgunsAllowed = math.floor(totalExosAllowed * exoRailgunRatio)

        if not MarineBrain.kRailgunExoEnabled then
            totalRailgunsAllowed = 0
        end

        local shouldBuyExo = totalExosAllowed > 0 and
            not marine:isa("JetpackMarine") and
            not HasGoodWeapon(marine) and
            totalExosAllowed - exoCounts.total > 0

        if not shouldBuyExo then
            return kNilAction
        end

        local wantRailgun = exoCounts.railguns < totalRailgunsAllowed and math.random() > 0.5
            and techTree:GetHasTech(kTechId.CannonPrototypeLab, true)
        local dualResearched = techTree:GetHasTech(kTechId.DualWeaponTech, true)

        local buyId = wantRailgun and (dualResearched and kTechId.DualRailgunExosuit or kTechId.ClawRailgunExosuit)
            or (dualResearched and kTechId.DualMinigunExosuit or kTechId.ClawMinigunExosuit)

        local buyCost = LookupTechData(buyId, kTechDataCostKey)
        if dualResearched then
            buyCost = buyCost + kClawExosuitCost
        end

        if resources < buyCost then
            buyId = wantRailgun and kTechId.ClawRailgunExosuit or kTechId.ClawMinigunExosuit
            if resources < LookupTechData(buyId, kTechDataCostKey) then
                return kNilAction
            end
        end

        local data = sdb:Get("nearestExoProto")
        local proto = data.proto
        local protoDist = data.distance

        if proto and protoDist then
            weight = GetMarineShopWeight( kMarineBrainObjectiveTypes.BuyExo, protoDist, marine )

            if bot.wantsExo then
                weight = weight + 5 -- gimme gimme gimme
            end
        else
            return kNilAction
        end

        return
        {
            name = name,
            weight = weight,
            structure = proto,
            buyId = buyId,
            limit = (totalExosAllowed - exoCounts.total),
            validate = kValidate.BuyTechId,
            perform = kExec.BuyTechId
        }
    end, -- BUY EXO

    function(bot, brain, marine)
        PROFILE("MarineBrain - RepairPower")
        -- Log("MarineBrain - RepairPower")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.RepairPower]
        local sdb = brain:GetSenses()
        local weight = 0
        local powerInfo = sdb:Get("nearestPower")
        local powernode = powerInfo and powerInfo.entity or nil

        if powernode ~= nil and powernode:GetIsDisabled() and powernode:GetCanBeHealed() then

            --local locationEnt = powernode:GetLocationEntity()
            local numOthers = brain.teamBrain:GetNumOthersAssignedToEntity( marine, powernode:GetId() )
            local maxOthers = 1
            local shouldBuildPowernode = powernode:HasConsumerRequiringPower()

            if shouldBuildPowernode and (numOthers <= maxOthers) then
                weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.RepairPower )
            end

        end

        return 
        { 
            name = name, 
            weight = weight,
            powernode = powernode,
            validate = kValidate.RepairPower,
            perform = kExec.RepairPower
        }
    end, -- REPAIR POWERNODE

    function(bot, brain, marine)    --BOT-TODO Review and revise this. It's really heavy handed for simple purchasing. Offload Unlock checks to TeamBrain, or similar
        PROFILE("MarineBrain - BuyWeapons")
        -- Log("MarineBrain - BuyWeapons")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.BuyWeapons]
        local sdb = brain:GetSenses()
        local primaryWep = marine:GetWeaponInHUDSlot(1)
        local weight = 0
        local targetArmory = nil
        local canAffordWeaponTechId = nil
        local roundTimeMinutes = GetGameMinutesPassed()

        local hasBoughtDesiredWeapon = primaryWep and primaryWep:GetTechId() == brain.activeWeaponPurchaseTechId

        if not hasBoughtDesiredWeapon and brain.activeWeaponPurchaseTechId ~= nil then
        --Update Armory position / target only (done in case of Recycle / Destroyed)

            local rich = marine:GetResources() >= kMarineRichPres
            local armoryGoal = sdb:Get(rich and "nearestArmory" or "nearbyArmory")
            local armory = armoryGoal and armoryGoal.armory or nil
            targetArmory = armory
            local targetDist = armoryGoal and armoryGoal.distance or nil
            local isAdvArmory = targetArmory ~= nil and targetArmory:isa("AdvancedArmory") or false

            local wantAdvancedWeapon = brain.activeWeaponPurchaseTechId ~= kTechId.Shotgun

            if wantAdvancedWeapon and not isAdvArmory then
            --Only update if needed
                local advArmoryGoal = sdb:Get(rich and "nearestAdvancedArmory" or "nearbyAdvancedArmory")
                if advArmoryGoal and advArmoryGoal.armory then
                    targetArmory = advArmoryGoal.armory
                    targetDist = advArmoryGoal.distance
                else
                --Adv armory doesn't exist, or was destroyed, bail-out on this action and decide again next
                --tick; keeping the choice parked a marine on an unreachable weapon with weight 0 for good
                    brain.activeWeaponPurchaseTechId = nil
                    targetArmory = nil
                    weight = 0
                end
            end

            if targetArmory then
                weight = GetMarineShopWeight( kMarineBrainObjectiveTypes.BuyWeapons, targetDist, marine )
            end

        --We've not decided on a Weapon yet, so go through decision routine accounting for saving for JP/Exo
        else

            -- Find all the weapons available for purchase.
            local availableWeapons = { }
            local weapons = enum({
                kTechId.HeavyMachineGun,
                kTechId.Shotgun,
                kTechId.Flamethrower,
                kTechId.GrenadeLauncher,
            })

            local weaponTechs = 
            {
                [kTechId.Shotgun] = kTechId.ShotgunTech,
                [kTechId.Flamethrower] = kTechId.AdvancedWeaponry,
                [kTechId.GrenadeLauncher] = kTechId.AdvancedWeaponry,
                [kTechId.HeavyMachineGun] = kTechId.AdvancedWeaponry,
            }

            local hasAnyOptions = false
            local techTree = GetTechTree(marine:GetTeamNumber())    --BOT-TODO This kind of thing could be cached in TeamBrain when Tech-Unlock message is triggered
            if techTree then
                for _, weaponTechId in ipairs(weapons) do
                    if techTree:GetHasTech(weaponTechs[weaponTechId], true) then
                        availableWeapons[#availableWeapons + 1] = weaponTechId
                        availableWeapons[weaponTechId] = true
                        hasAnyOptions = true
                    end
                end
            end
            
            --If nothing is unlocked, bail now, and only check if we've got a Rifle
            if primaryWep and primaryWep:GetMapName() == Rifle.kMapName and hasAnyOptions then

                -- See if the Marine can afford anything.
                local resources = marine:GetResources()
                local hard = brain.teamBrain:GetBotSkillTier() >= 6

            --BOT-TODO Saving for JP/Exo should factor in team state (e.g. losing, or JP/Exo tech not available yet); saving
            --unconditionally leaves bots on Rifles and favours aliens the longer a round goes.
                
                    
                if roundTimeMinutes > 2 then    --BOT-TODO Tune this, or just remove (although, logical purpose of it _IS_ valid...)
                --ignore thing which cannot be reached (Pres) within X timespan
                    
                --BOT-TODO Come up with a better way to select Exo/JPs ...using math.random() is HORRIBLE and devoid of contextuality...
                    if not bot.decidedIfSavingForExo then
                        bot.decidedIfSavingForExo = true
                        bot.wantsExo = math.random() < 0.4
                    end
                    
                    if not bot.decidedIfSavingForJetpack then
                        bot.decidedIfSavingForJetpack = true
                        bot.wantsJetpack = not bot.wantsExo and (hard or math.random() < 0.3)
                    end
                    
                    
                    -- always try to reserve enough for an exo, unless the team is at BuyExo's cap of one per three players
                    local exoSlotsFree = sdb:Get("exoCounts").total < math.floor(GetGamerules():GetTeam(marine:GetTeamNumber()):GetNumPlayers() / 3)
                    if bot.wantsExo and exoSlotsFree and techTree:GetHasTech(kTechId.ExosuitPrototypeLab, true) then
                        resources = resources - LookupTechData(kTechId.ClawMinigunExosuit, kTechDataCostKey)
                    end
                    
                    if bot.wantsJetpack and not hard and not marine:isa("JetpackMarine") and techTree:GetHasTech(kTechId.JetpackPrototypeLab, true) then
                        resources = resources - LookupTechData(kTechId.Jetpack, kTechDataCostKey)
                    end

                end
                
                --BOT-TODO Revise below, and use some kind of lookup table via TeamBrain (or similar) which marks what all other Marines have, try to bias towards to fill "gaps"
                for _, techId in ipairs(availableWeapons) do
                    
                    local skip = hard and (techId == kTechId.Flamethrower or techId == kTechId.GrenadeLauncher
                        or (techId == kTechId.HeavyMachineGun and bot:GetId() % 3 == 0))
                    if not skip and resources >= LookupTechData(techId, kTechDataCostKey) then
                        
                        canAffordWeaponTechId = techId
                        --Continue checking the other weapons with a 50% chance each
                        if hard or math.random() > 0.5 then     --BOT-TODO Use bot personality (see PlayerBot_Server.lua) instead of a coin flip
                            break
                        end
                        
                    end
                    
                end
                
                --Set the desired Weapon, on next weight-compute time, the armory checks will be done
                --While this does effectively defer the this action, it reduces need/complexity to NOT check for armory this pass (since we cache desired TechID)
                brain.activeWeaponPurchaseTechId = canAffordWeaponTechId

            end

        end
        
        return 
        { 
            name = name, 
            weight = weight,
            --fastUpdate = true,
            targetArmory = targetArmory,
            validate = kValidate.BuyWeapons,
            perform = kExec.BuyWeapons
        }
    end, -- BUY WEAPONS

    function(bot, brain, marine)    --FIXME This should check for JPs on ground FIRST, then fail-over to purchase
        PROFILE("MarineBrain - BuyJetpack")
        -- Log("MarineBrain - BuyJetpack")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.BuyJetpack]
        local sdb = brain:GetSenses()

        local data = sdb:Get("nearestAdvancedArmory")
        local armory = data.armory
        local armoryDist = data.distance
        local weight = 0
        local resources = marine:GetResources()

        local techTree = GetTechTree(marine:GetTeamNumber())

        if armory and armoryDist and not marine:isa("JetpackMarine") and techTree:GetHasTech(kTechId.JetpackPrototypeLab, true) and resources >= LookupTechData(kTechId.Jetpack, kTechDataCostKey) then
            weight = GetMarineShopWeight( kMarineBrainObjectiveTypes.BuyJetpack, armoryDist, marine )
                    
            if bot.wantsJetpack then
                weight = weight + 5 -- gimme gimme gimme
            end
        end
        
        return 
        { 
            name = name, 
            weight = weight,
            structure = armory,
            buyId = kTechId.Jetpack,
            validate = kValidate.BuyTechId,
            perform = kExec.BuyTechId
        }
    end, -- BUY JETPACK

    function(bot, brain, marine)
        PROFILE("MarineBrain - BuyMines")
        -- Log("MarineBrain - BuyMines")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.BuyMines]
        local sdb = brain:GetSenses()

        local data = sdb:Get("nearbyArmory")
        local armory = data.armory
        local weight = 0
        local resources = marine:GetResources()

        local techTree = GetTechTree(marine:GetTeamNumber())
        local lastBuyMines = brain.lastBoughtMines or 0.0

        -- Don't buy mines if we're saving for exos, we don't have enough money for an advanced weapon, or we've recently bought a mine
        local shouldBuyMines = (lastBuyMines + 60) < Shared.GetTime() and resources >= 20 and not bot.wantsExo

        if armory and techTree:GetHasTech(kTechId.MinesTech, true) and not marine:GetWeaponInHUDSlot(4) and (GetWarmupActive() or shouldBuyMines) then
            weight = GetMarineShopWeight( kMarineBrainObjectiveTypes.BuyMines, data.distance, marine )
        end

        return
        {
            name = name,
            weight = weight,
            structure = armory,
            buyId = kTechId.LayMines,
            updateKey = 'lastBoughtMines',
            validate = kValidate.BuyTechId,
            perform = kExec.BuyTechId
        }
    end, -- BUY JETPACK

    function(bot, brain, marine)
        PROFILE("MarineBrain - GuardNearestHuman")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.GuardNearestHuman]
        local sdb = brain:GetSenses()
        local weight = 0

        local targetData = sdb:Get("nearestHuman")
        local target = targetData and targetData.player or nil
        local dist = targetData and targetData.distance or 999
        local ammoFraction = sdb:Get("ammoFraction")

        local requester = GetLiveFollowRequester(brain, marine)
        local isFollowRequest = requester and ammoFraction > 0.1 and marine:GetHealthFraction() >= kFollowMeMinHealth

        if isFollowRequest then
            target = requester
            weight = GetMarineFollowMeWeight()
        elseif target ~= nil and dist < 15 and ammoFraction > 0.1 then
            local targetId = target.GetId and target:GetId() or nil

            if targetId then
                local numOthers = brain.teamBrain:GetNumOthersAssignedToEntity( marine, targetId )
                if numOthers and numOthers == 0 and not brain.teamBrain:GetIsAssignedToEntity( marine, targetId ) then
                    weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.GuardNearestHuman )
                end
            end
        end

        return 
        { 
            name = name, 
            weight = weight,
            fastUpdate = true,  --required for mimic stuff
            target = target,
            isFollowRequest = isFollowRequest,
            validate = kValidate.GuardNearestHuman,
            perform = kExec.GuardNearestHuman
        }
    end, -- GUARD HUMAN (MAINTAIN DIST, RANDOM LOOK AROUND)

    function(bot, brain, marine)
        PROFILE("MarineBrain - SquadUp")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.SquadUp]
        local sdb = brain:GetSenses()
        local weight = 0

        -- SquadUp outranks TakeTerritory by half a point
        if kHivePush.GetCanTakeFreshHive(brain, marine) then
            return kNilAction
        end

        local friendData = sdb:Get("nearestFriendlyMarine")
        local target = friendData.marine
        local dist = friendData.distance or 999
        local marinePos = marine:GetOrigin()
        local nearestCC = GetNearest(marinePos, "CommandStation", marine:GetTeamNumber())
        local inBase = nearestCC ~= nil and (nearestCC:GetOrigin() - marinePos):GetLength() < kMarineSquadBaseDist
        local armoryData = sdb:Get("nearestArmory")
        local atArmory = armoryData and armoryData.armory ~= nil and armoryData.distance < 2

        -- 79 % of rig marine deaths had no teammate within 10 m and 78 % were to a single skulk: pair up before roaming.
        -- Outranks TakeTerritory, PressureEnemyNaturals and explore, yields to orders, threats, pings and the armory top-up.
        -- The ammo gate matches the Retreat release (0.4), and a marine restocking at an armory finishes first.
        local reinforcing = brain.teamBrain.GetLaneReinforceTarget and brain.teamBrain:GetLaneReinforceTarget(marine)
        if target and dist > kMarineSquadAloneDist and not inBase and not atArmory and not reinforcing and
                marine:GetHealthFraction() > 0.6 and sdb:Get("ammoFraction") >= 0.4 and
                Shared.GetTime() - (brain.timeSquadUpEnd or 0) > kMarineSquadCooldown then
            weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.TakeTerritory ) + 0.5
        end

        return
        {
            name = name,
            weight = weight,
            target = target,
            validate = kValidate.SquadUp,
            perform = kExec.SquadUp
        }
    end, -- SQUAD UP (JOIN THE NEAREST TEAMMATE BEFORE ROAMING)

    function(bot, brain, marine)
        PROFILE("MarineBrain - GuardNearestExo")

        local name = kMarineBrainObjectiveTypes[kMarineBrainObjectiveTypes.GuardNearestExo]
        local sdb = brain:GetSenses()
        local weight = 0

        local targetData = sdb:Get("nearestExo")
        local target = targetData and targetData.exo or nil
        local dist = targetData and targetData.distance or 999

        local hasWelder = sdb:Get("welder") ~= nil and marine:GetHealthFraction() >= 0.4
        -- the validator drops a target on another floor at once; picking it anyway churned the goal every tick
        if hasWelder and target ~= nil and math.abs(marine:GetOrigin().y - target:GetOrigin().y) > 8.5 then
            hasWelder = false
        end
        if target ~= nil and dist < (hasWelder and kMarineExoEscortRange or 15) then
            local targetId = target.GetId and target:GetId() or nil

            if targetId then
                local numOthers = brain.teamBrain:GetNumOthersAssignedToEntity( marine, targetId )

                if numOthers and numOthers == 0 then    -- and not brain.teamBrain:GetIsAssignedToEntity( marine, targetId ) 
                    weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.GuardNearestExo )
                    -- nothing else welds an exo: the one welder marine escorts it ahead of territory and squad-up
                    if hasWelder then
                        weight = GetMarineObjectiveBaselineWeight( kMarineBrainObjectiveTypes.TakeTerritory ) + 0.75
                    end
                end
            end
        end

        return 
        { 
            name = name, 
            weight = weight,
            fastUpdate = true,  --required for mimic stuff
            target = target,
            validate = hasWelder and kValidate.EscortExo or kValidate.GuardNearestHuman, --reuse GuardNearestHuman internals
            perform = kExec.GuardNearestHuman
        }
    end, -- GUARD EXO (MAINTAIN DIST, RANDOM LOOK AROUND)

    function(bot, brain, marine)
        PROFILE("MarineBrain - ReinforceLane")

        local teamBrain = brain.teamBrain
        if not teamBrain.GetLaneReinforceTarget then
            return kNilAction
        end

        local position, location, threatLocation = teamBrain:GetLaneReinforceTarget(marine)
        if not position or brain:GetSenses():Get("ammoFraction") < 0.2 or marine:GetHealthFraction() < 0.4 then
            return kNilAction
        end

        local name, weight = MarineObjectiveWeights:Get(kMarineBrainObjectiveTypes.ReinforceLane)
        local gateways = GetLocationGraph().locationGateways[location]

        return
        {
            name = name,
            weight = weight,
            location = location,
            position = position,
            lookPos = gateways and threatLocation and gateways[threatLocation] or nil,
            validate = kValidate.ReinforceLane,
            perform = kExec.ReinforceLane
        }
    end, -- STAND BETWEEN A RUSH DOWN A LANE AND OUR BASE

    function(bot, brain, marine)
        PROFILE("MarineBrain - AwaitLaneBuddy")

        local teamBrain = brain.teamBrain
        local lane = teamBrain.GetLane and teamBrain:GetLane(marine)
        if not lane or teamBrain:GetBotSkillTier() >= kMarinePushSoloSkillTier or
                not teamBrain:GetIsHomeLocation(marine:GetLocationName()) then
            return kNilAction
        end

        -- one wait per life: the player entity is new after every respawn
        local now = Shared.GetTime()
        if brain.buddyWaitMarineId ~= marine:GetId() then
            brain.buddyWaitMarineId = marine:GetId()
            brain.buddyWaitUntil = now + kMarineBuddyWaitTime
        end

        if not GetShouldAwaitLaneBuddy(brain, marine, lane) then
            return kNilAction
        end

        local name, weight = MarineObjectiveWeights:Get(kMarineBrainObjectiveTypes.AwaitLaneBuddy)
        return
        {
            name = name,
            weight = weight,
            lane = lane,
            validate = kValidate.AwaitLaneBuddy,
            perform = kExec.AwaitLaneBuddy
        }
    end, -- WAIT IN BASE FOR THE NEXT SPAWN OF OUR LANE INSTEAD OF WALKING OUT ALONE

    function(bot, brain, marine)
        PROFILE("MarineBrain - SecureResPoint")

        local teamBrain = brain.teamBrain
        local lane = teamBrain.GetLane and teamBrain:GetLane(marine)
        if not lane or teamBrain:GetLaneRole(marine) ~= "hold" then
            return kNilAction
        end

        if brain:GetSenses():Get("ammoFraction") < 0.2 or marine:GetHealthFraction() < 0.4 then
            return kNilAction
        end

        local name, weight = MarineObjectiveWeights:Get(kMarineBrainObjectiveTypes.SecureResPoint)
        local enemyTeamLoc = GetTeamBrain(GetEnemyTeamNumber(marine:GetTeamNumber())).initialTechPointLoc
        local maxOtherHolders = teamBrain:GetBotSkillTier() < kMarinePushSoloSkillTier and 1 or 0

        local target, guard
        for i = 1, #lane.holdRtLocs do
            local loc = lane.holdRtLocs[i]
            local state = teamBrain:GetLaneRtState(loc)
            if state and state.work and teamBrain:GetNumOthersAssignedToEntity(marine, "secure-" .. loc) <= maxOtherHolders then
                target = loc
                break
            end
        end

        if not target then
            for i = #lane.holdRtLocs, 1, -1 do
                local loc = lane.holdRtLocs[i]
                local state = teamBrain:GetLaneRtState(loc)
                if state and state.owned and teamBrain:GetNumOthersAssignedToEntity(marine, "secure-" .. loc) <= maxOtherHolders then
                    target = loc
                    guard = true
                    break
                end
            end
        end

        if not target then
            return kNilAction
        end

        return
        {
            name = name,
            weight = weight,
            lane = lane,
            location = target,
            guard = guard == true,
            threatGatewayPos = enemyTeamLoc and GetThreatGatewayForLocation(target, enemyTeamLoc) or nil,
            validate = kValidate.SecureResPoint,
            perform = kExec.SecureResPoint
        }
    end, -- SECURE THE NEXT RES POINT IN OUR LANE, OR GUARD ITS MOST FORWARD ONE

    function(bot, brain, marine)
        --[[
        This action is only applicable when exploring, and move near a Res Node in the early game.
        The idea behind it is for Marines to build their naturals faster, instead of skipping past.
        --]]
        PROFILE("MarineBrain  -  AwaitEarlyResPlacement")

        local name, weight = MarineObjectiveWeights:Get(kMarineBrainObjectiveTypes.AwaitEarlyResPlacement)

        local awaitableResNode
        local threatGatewayPos

        local roundMinutesPassed = GetGameMinutesPassed() --returns decimal values (e.g. 63 second == 1.05), so use math.random to add minor variance
        local teamBrain = GetTeamBrain(marine:GetTeamNumber())
        local enemyTeamLoc = GetTeamBrain(GetEnemyTeamNumber(teamBrain.teamNumber)).initialTechPointLoc

        local limit = kMarineAwaitEarlyResDropLimit + 0.01 + math.random() * 0.14
        local isEarly = roundMinutesPassed <= limit
        if not isEarly then
            limit = roundMinutesPassed + kMarineAwaitResDropWait
        end

        -- Early: hold a natural. Later: stand at the nearest free node the commander could drop on
        -- (no alien presence in the room, not an enemy natural before 5 min), so the drop rule
        -- "marine near the node" is met on purpose instead of by chance while exploring.
        local commander = not isEarly and marine:GetTeam():GetCommander()
        local lateAllowed = not isEarly
            and commander and commander:GetIsVirtual()
            and teamBrain:GetNumOtherBotsWithGoal(bot, name) < kMarineAwaitResDropBots
            and #GetEntitiesAliveForTeam("ResourceTower", marine:GetTeamNumber()) < GetExtractorCapForRoundTime(roundMinutesPassed)

        if isEarly or lateAllowed then

            local naturals = GetLocationGraph():GetNaturalRtsForTechpoint(teamBrain.initialTechPointLoc)
            local enemyNaturals = GetLocationGraph():GetNaturalRtsForTechpoint(enemyTeamLoc)
            local resNodes = GetEntities( "ResourcePoint" )
            local origin = marine:GetOrigin()
            local bestDist

            for i = 1, #resNodes do

                local resNode = resNodes[i]
                local location = resNode:GetLocationName()
                local numOthers = teamBrain:GetNumOthersAssignedToEntity(marine, resNode:GetId())

                local skipped = resNode:GetId() == brain.awaitResSkipId and Shared.GetTime() < (brain.awaitResSkipUntil or 0)

                if location and location ~= "" and not resNode:GetAttached() and numOthers == 0 and not skipped then

                    local wanted
                    if isEarly then
                        wanted = naturals and naturals:Contains(location)
                    else
                        wanted = not (enemyNaturals and enemyNaturals:Contains(location) and roundMinutesPassed < 5)
                            and GetIsRoomDroppableOrCystOnly(location, marine:GetTeamNumber())
                    end

                    if wanted then
                        local dist = isEarly and 0 or origin:GetDistance(resNode:GetOrigin())
                        if not bestDist or dist < bestDist then
                            bestDist = dist
                            awaitableResNode = resNode
                            --Determine which gateway hostiles would be most likely to enter this location from
                            threatGatewayPos = GetThreatGatewayForLocation(location, enemyTeamLoc)
                            if isEarly then
                                break
                            end
                        end
                    end

                end

            end

        end

        if not awaitableResNode then
            return kNilAction
        end

        return
        {
            name = name,
            weight = weight,
            resNode = awaitableResNode,
            threatGatewayPos = threatGatewayPos,
            limit = limit,
            isEarly = isEarly,
            validate = kValidate.AwaitEarlyResDrop,
            perform = kExec.AwaitEarlyResPlacement
        }
    end,  --AWAIT BUILDING PLACEMENT

    function(bot, brain, marine)

        local name, weight = MarineObjectiveWeights:Get(kMarineBrainObjectiveTypes.PressureEnemyNaturals)

        local sdb = brain:GetSenses()
        local teamBrain = GetTeamBrain(marine:GetTeamNumber())
        local enemyTeam = GetEnemyTeamNumber(marine:GetTeamNumber())
        local enemyTechpoint = GetTeamBrain(enemyTeam).initialTechPointLoc

        local locGraph = GetLocationGraph()

        local ammoFraction = sdb:Get("ammoFraction")
        local healthFraction = marine:GetHealthFraction()

        -- Don't go pressuring naturals if we won't survive
        if ammoFraction < 0.2 or healthFraction < 0.4 then
            return kNilAction
        end

        -- assume any "decent" player will know where the enemy spawned based on map knowledge
        local naturals = locGraph:GetNaturalRtsForTechpoint(enemyTechpoint)
        local marineLoc = marine:GetLocationName()

        if not marineLoc or marineLoc == "" then
            return kNilAction
        end

        local lane = teamBrain.GetLane and teamBrain:GetLane(marine)
        if lane and teamBrain:GetLaneRole(marine) ~= "push" then
            return kNilAction
        end

        -- BOT-TODO: enable once tested
        -- if bot.aggroAbility < kMarinePressureEnemyThreshold then
        --     return kNilAction
        -- end

        local bestNatural = nil
        local bestPos = nil
        local stagePos = nil

        -- the enemy side of our lane, deepest first
        if lane then
            local enemyCommandLocations = GetTeamBrain(enemyTeam).commandLocations
            for i = #lane.pushRtLocs, 1, -1 do
                local loc = lane.pushRtLocs[i]
                local state = teamBrain:GetLaneRtState(loc)
                local isEnemyRt = (state and state.enemyId ~= nil) or
                    (naturals and naturals:Contains(loc) and not (state and state.owned))

                if isEnemyRt and not enemyCommandLocations:Contains(loc) and
                        teamBrain:GetNumOthersAssignedToEntity(marine, "assault-" .. loc) +
                        teamBrain:GetNumOtherBotsWithGoalDetails(bot, "TakeTerritory", "location", loc) <= 1 then
                    local gatewayInfo = loc ~= marineLoc and locGraph:GetGatewayDistance(marineLoc, loc)
                    bestPos = gatewayInfo and gatewayInfo.exitGatePos or locGraph:GetExplorePointForLocationName(loc)
                    if bestPos then
                        bestNatural = loc
                        break
                    end
                end
            end

            if bestNatural and teamBrain:GetBotSkillTier() < kMarinePushSoloSkillTier then
                local soloAllowed = lane.secured and (brain.soloPushAllowedUntil or 0) > Shared.GetTime()
                    and not GetIsLifeformSeenAt(teamBrain, bestNatural, enemyTeam)
                if not soloAllowed then
                    stagePos = locGraph:GetExplorePointForLocationName(teamBrain:GetLaneStageLocation(lane))
                end
            end
        end

        if not bestNatural then

            if lane or not naturals or #naturals == 0 then
                return kNilAction
            end

            -- two all game: a lone marine needs ~70 s on a 2300/225 harvester and dies to the first skulk
            local maxBots = 2

            -- Use goal rather than entity assignment to ensure bots in combat still count as being assigned to pressure naturals
            if teamBrain:GetNumOtherBotsWithGoal(bot, name) >= maxBots then
                return kNilAction
            end

            local bestDist = 999.0

            -- Find the closest natural RT to us to go pressure
            for i = 1, #naturals do

                local natural = naturals[i]

                local gatewayInfo = locGraph:GetGatewayDistance(marineLoc, natural)

                if gatewayInfo then

                    -- The guts of GetBotWalkDistance, but we already know our source and target locations
                    local walkDist = marine:GetOrigin():GetDistance(gatewayInfo.enterGatePos) + gatewayInfo.distance

                    -- Don't go for naturals that already have a bot assigned to them or present
                    local assigned = teamBrain:GetNumOthersAssignedToEntity(marine, "assault-" .. natural)
                    assigned = assigned + teamBrain:GetNumOtherBotsWithGoalDetails(bot, "TakeTerritory", "location", natural)

                    if assigned <= 1 and walkDist < bestDist then
                        bestDist = walkDist
                        bestNatural = natural
                        bestPos = gatewayInfo.exitGatePos
                    end

                end

            end

            if not bestNatural then
                return kNilAction
            end

        end

        -- Find the first gateway back to the enemy techpoint (to look at)
        local threatGateway = enemyTechpoint and GetThreatGatewayForLocation(bestNatural, enemyTechpoint) or nil

        -- Log("[%s] wants to pressure natural %s of techpoint %s", marine, bestNatural, enemyTechpoint)

        return {
            name = name,
            weight = weight,
            lane = lane,
            location = bestNatural,
            position = bestPos,
            stagePos = stagePos,
            threatGatewayPos = threatGateway,
            validate = kValidate.PressureNaturals,
            perform = kExec.PressureNaturals
        }

    end,  --RUSH ENEMY NATURALS

    CreateExploreAction( 0.5,
        function( pos, targetPos, bot, brain, move )
            if gBotDebug:Get("debugall") or brain.debug then
                DebugLine(brain.player:GetEyePos(), targetPos + Vector(0,1,0), 0.0, 0,0,1,1, true)
            end
            brain.teamBrain:UnassignPlayer(brain.player)
            SwitchToExploreWeapon(brain.player, brain:GetSenses())
            PerformMove(pos, targetPos, bot, brain, move)
            move.commands = AddMoveCommand( move.commands, Move.MovementModifier )
        end     --EXPLORE
    ),
}



---------------------------------------------------------------------------------------------------
---------------------------------------------------------------------------------------------------

---@param mem TeamBrain.Memory
local IsLifeformThreat = function(mem)
    local t = mem.btype
    local isThreat = t >= kMinimapBlipType.Skulk and t <= kMinimapBlipType.Gorge
        or t == kMinimapBlipType.Drifter
        or t == kMinimapBlipType.Whip
        or t == kMinimapBlipType.Hydra

    return isThreat
end

--  Immediate Actions  ----------------------------------------------------------------------------

kExec.AttackLifeforms = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecAttackLifeforms")
    local threat = action.threat
    local sdb = brain:GetSenses()

    if threat then

        brain.teamBrain:UnassignPlayer(marine)

        local target = Shared.GetEntity(threat.memory.entId)
        local dist = GetDistanceToTouch(marine, target)
        local primaryWeapon = marine:GetWeaponInHUDSlot(1)

        local primaryMapName = primaryWeapon and primaryWeapon:GetMapName()
        local outranged = primaryMapName == GrenadeLauncher.kMapName
            or primaryMapName == Shotgun.kMapName and dist > 12
            or primaryMapName == Flamethrower.kMapName and dist > 7

        if outranged and brain.unreachable and brain.unreachTargetId == threat.memory.entId and sdb:Get("pistolClipFraction") > 0 then
            SwitchToPistol(marine)
        elseif primaryWeapon and primaryWeapon:GetMapName() == GrenadeLauncher.kMapName and dist < 5.5 then
            -- Switch to our pistol and fight as a last-ditch effort
            SwitchToPistol(marine)
        elseif sdb:Get("clipFraction") > 0.0 or (target.GetHealthFraction and target:GetHealthFraction() > 0.7 and sdb:Get("ammoFraction") > 0
                and (dist >= 15 or sdb:Get("pistolClipFraction") <= 0) ) then
            SwitchToPrimary(marine)
        else
            SwitchToPistol(marine)
        end

        brain.teamBrain:AssignPlayerToEntity( marine, threat.memory.entId )
        PerformAttack( marine:GetEyePos(), threat.memory, bot, brain, move )

    end
end

kExec.AttackStructures = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecAttackStructures")

    local sdb = brain:GetSenses()
    local memory = action.threat
    local target = Shared.GetEntity(memory.entId)

    brain.teamBrain:UnassignPlayer(marine)
    brain.teamBrain:AssignPlayerToEntity( marine, memory.entId )

    if sdb:Get("ammoFraction") > 0 then
        SwitchToPrimary(marine)
    else
        if target:GetHealthScalar() <= 0.15 and sdb:Get("ammoFraction") == 0 then
        --just try to kill asap
            SwitchToPistol(marine)
        end
    end

    local cyst = target:isa("Harvester") and GetHarvesterFeedCyst(target, bot)
    if cyst then
        PerformAttackStructure( marine:GetEyePos(), cyst, cyst:GetOrigin(), bot, brain, move )
    else
        PerformAttackStructure( marine:GetEyePos(), target, memory.lastSeenPos, bot, brain, move )
    end

end

kExec.AttackBabblers = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecAttackBabblers")

    local babblerData = action.babblerData
    if babblerData and babblerData.entity then
        local babbler = babblerData.entity
        SwitchToPrimary(marine)
        PerformAttackEntity(marine:GetEyePos(), babbler, babbler:GetEngagementPoint(), bot, brain, move )
    end
end

kExec.ReloadPrimary = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecReloadPrimary")

    if action.threat then
        local target = Shared.GetEntity(action.threat.memory.entId)
        -- move away from biggest threat
        if target and target:isa("Player") then
            --BOT-TODO random strafe? ...or strafe+jump? basically, only time this occurs is IN combat
            if action.threat.distance < 20 then
                bot:GetMotion():SetDesiredMoveDirection(marine:GetOrigin() - target:GetOrigin())
            else
                bot:GetMotion():SetDesiredMoveDirection(nil)
            end
            bot:GetMotion():SetDesiredViewTarget( target:GetEngagementPoint() )
        end
    end

    SwitchToPrimary(marine)
    move.commands = AddMoveCommand(move.commands, Move.Reload)
end

kExec.ReloadPistol = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecReloadPistol")
    if action.threat then
        local target = Shared.GetEntity(action.threat.memory.entId)
        
        if target and target:isa("Player") then --babbler? hydra?
            -- move away from biggest threat
            
            --BOT-TODO random strafe? ...or strafe+jump? basically, only time this occurs is IN combat
            
            --TODO Randomize jump if target within X range
            
            bot:GetMotion():SetDesiredMoveDirection(marine:GetOrigin() - target:GetOrigin())
            bot:GetMotion():SetDesiredViewTarget( target:GetEngagementPoint() )
            
        end
    end
    
    local pistolWep = action.weapon
    if pistolWep and pistolWep:GetClip() / pistolWep:GetClipSize() < 1 then
        SwitchToPistol(marine)
    else
        SwitchToPrimary(marine)
    end
    
    move.commands = AddMoveCommand(move.commands, Move.Reload)
end

kExec.FindMedpack = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecFindMedpack")
    if action.bestMed then
        PerformMove( marine:GetOrigin(), action.bestMed:GetOrigin(), bot, brain, move )
    end
end

kExec.FindAmmopack = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecFindMedpack")
    if action.bestPack then
        PerformMove( marine:GetOrigin(), action.bestPack:GetOrigin(), bot, brain, move )
    end
end

kExec.PickupDroppedWeapons = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecPickupDroppedWeapons")

    local bestGun = action.bestGun
    local bestDist = action.bestDist

    if bestGun ~= nil then
        -- a marine within 1.5 m resets the weapon's expiry, so one out of reach never goes away on its own
        local now = Shared.GetTime()
        local gunId = bestGun:GetId()
        if brain.weaponChaseId ~= gunId or now - brain.weaponChaseTick > 1 or bestDist < brain.weaponChaseDist - 0.5 then
            brain.weaponChaseId = gunId
            brain.weaponChaseDist = bestDist
            brain.weaponChaseSince = now
        elseif now - brain.weaponChaseSince > kWeaponChaseStallTime then
            brain.skipWeapons = brain.skipWeapons or {}
            brain.skipWeapons[gunId] = now + kMarineUnreachableIgnoreTime
            return
        end
        brain.weaponChaseTick = now
        PerformMove( marine:GetOrigin(), bestGun:GetOrigin(), bot, brain, move )
        bot:GetMotion():SetDesiredViewTarget( bestGun:GetOrigin() )
        if bestDist < 1.5 and marine:GetWeaponInHUDSlot(1) then
            SwitchToPrimary(marine)
            move.commands = AddMoveCommand( move.commands, Move.Drop )
        end
    elseif action.jetpack ~= nil then
        local jetpack = action.jetpack
        -- a permanent entity: one out of reach would hold every marine nearby for the rest of the round
        if brain.jetpackChaseId ~= jetpack:GetId() then
            brain.jetpackChaseId = jetpack:GetId()
            brain.jetpackChaseStart = Shared.GetTime()
        elseif Shared.GetTime() - brain.jetpackChaseStart > kJetpackChaseTime then
            brain.skipJetpacks = brain.skipJetpacks or {}
            brain.skipJetpacks[jetpack:GetId()] = true
            return
        end
        if action.jetpackDist > 1.5 then
            PerformMove( marine:GetOrigin(), jetpack:GetOrigin(), bot, brain, move )
        else
            bot:GetMotion():SetDesiredMoveTarget( nil )
            move.commands = AddMoveCommand( move.commands, Move.Use )
        end
        bot:GetMotion():SetDesiredViewTarget( jetpack:GetOrigin() )
    end
end

kExec.ClearCysts = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecClearCysts")

    local cyst = action.cyst.entity
    assert(cyst ~= nil)

    --[[
    BOT-FIXME Switching to welder results in Marine just micro-circling the cyst origin and never being able to attack, for some reason.

    local invWelder = marine:GetWeapon(Welder.kMapName)
    if invWelder then
        SwitchToWelder(marine)
    else
        SwitchToPrimary(marine)
    end
    --]]

    SwitchToPrimary(marine)

    --Note: Cysts are a special-aim case, so BotAim just points directly at their origin (otherwise, it'll miss them)
    if cyst:GetIsAlive() then
        PerformAttackStructure( marine:GetEyePos(), cyst, cyst:GetOrigin(), bot, brain, move )
    end

end

kExec.BuildNearbyStructure = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecBuildNearbyStructure")

    local target = action.target
    local originalTarget = action.originalTarget
    local targetId = originalTarget and originalTarget:GetId() or target:GetId()

    brain.teamBrain:UnassignPlayer( marine )
    brain.teamBrain:AssignPlayerToEntity( marine, targetId )

    --Switch from PowerNode (local target) to 'actual' build target (local originalTarget)
    --However, in cases where node is already built, confirm there is not 'original'
    if originalTarget and target:GetIsBuilt() and target:GetPowerState() == PowerPoint.kPowerState.socketed and not originalTarget:GetIsBuilt() then
        target = originalTarget
    end

    PerformUse( marine, target, bot, brain , move )

end

kExec.WeldNearest = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecWeldNearest")

    local weldTarget = action.weldTarget

    brain.lastWeldTargetId = weldTarget:GetId()
    brain.teamBrain:UnassignPlayer(marine)
    brain.teamBrain:AssignPlayerToEntity( marine, weldTarget:GetId() )

    SwitchToWelder(marine)
    PerformWeld( marine, weldTarget, bot, brain , move )
end

kExec.MountExosuit = function(move, bot, brain, marine, action)
    PROFILE("MarineBrain - ExecMountExosuit")

    local exo = action.exo

    if exo then
        local touchDist = GetDistanceToTouch( marine:GetEyePos(), exo, GetBotLocationHint(marine) )
        if touchDist > 1.5 then
            PerformMove( marine:GetOrigin(), exo:GetEngagementPoint(), bot, brain, move )

        else
            brain.buyTargetId = nil
            bot:GetMotion():SetDesiredViewTarget( exo:GetEngagementPoint() )
            bot:GetMotion():SetDesiredMoveTarget( nil )
            move.commands = AddMoveCommand(move.commands, Move.Use)
        end
    end
end



local kMarineBrainActionTypesOrderScale = 10

--[[
This enum list is the label and priority order of ALL possible MarineBrain actions.
The weight below is highest to lowest. All Marine actions are ordered in scale of 10, highest to lowest.
So, kMarineBrainActionTypes.AttackLifeforms is 21st (highest priority), thus 21 * 10 = 210 weight.
This stepping gives us enough room to tweak/tune within an action (increasing X factor), and provides
consistent behavior/planning/debugging.

Note: All of kMarineBrainActionTypes are considered to be acted upon immediately.
--]]
local kMarineBrainActionTypes = enum({
--Combat Actions--
    "AttackLifeforms",
    "AttackBabblers",
    "AttackStructures",
    "ReloadPrimaryWeapon",
    "ReloadPistol",
    "FindMedpack",
    "FindAmmopack",
    "PickupDroppedWeapons",
    --TODO Add action that just cycles weapon from self-primary (to reset its despawn time)? -- Filter this by Veteran persona?

--Building/Team Actions--
    "FollowOrder",
    "ClearCysts",
    "BuildNearbyStructure",

--Support-Team Actions--
    "WeldNearest",
    "MountExosuit",
})

local function GetMarineActionBaselineWeight( actionId )
    assert(kMarineBrainActionTypes[kMarineBrainActionTypes[actionId]], "Error: Invalid MarineBrain action-id passed")

    local totalActions = #kMarineBrainActionTypes
    local actionOrderId = kMarineBrainActionTypes[kMarineBrainActionTypes[actionId]] --numeric index, not string

    --invert numeric index value and scale, the results in lower value, the higher the index. Which means
    --the Enum of actions is shown and used in a natural order (i.e. order of enum value declaration IS the priority)
    local actionWeightOrder = totalActions - (actionOrderId - 1)
    
    --final action base-line weight value
    return actionWeightOrder * kMarineBrainActionTypesOrderScale
end




local function HasHighPriorityTask(bot, brain, player)
    return bot:GetPlayerOrder(player) or
        ( brain.goalAction and brain.goalAction.weight >= MarineObjectiveWeights:GetWeight(kMarineBrainObjectiveTypes.RespondToLowThreat) )
end

------------------------------------------
--  Each want function should return the fuzzy weight or tree along with a closure to perform the action
--  The order they are listed should not really matter, but it is used to break ties (again, ties should be unlikely given we are using fuzzy, interpolated eval)
--  Must NOT be local, since MarineBrain uses it.
------------------------------------------
kMarineBrainActions =
{

    function(bot, brain, marine) 

        PROFILE("MarineBrain - AttackLifeforms")
        local name = kMarineBrainActionTypes[kMarineBrainActionTypes.AttackLifeforms]

        local sdb = brain:GetSenses()
        local threat = sdb:Get("biggestLifeformThreat")
        local responseDist = 35
        local weight = 0

        if threat ~= nil and sdb:Get("weaponOrPistolReady") then
            --BOT-TODO: need a better threshold for responding to high-threat targets that are further away
            -- minimum threat response range of 35 meters, scales up to 105 meters for lifeforms attacking a command structure
            if threat.distance <= responseDist * math.max(1.0, threat.memory.threat) then
                weight = GetMarineActionBaselineWeight( kMarineBrainActionTypes.AttackLifeforms )
            end

            local threatLoc = threat.memory.lastSeenLoc
            if weight > 0 and threat.distance > kHivePush.roomChaseDist and threatLoc ~= marine:GetLocationName()
                    and brain.teamBrain:GetIsHiveLocation(threatLoc)
                    and not (brain.goalAction and brain.goalAction.name == "TakeTerritory") then
                -- trace last: it only runs for the few bots looking into a hive room
                local target = Shared.GetEntity(threat.memory.entId)
                if not target or not bot:GetBotCanSeeTarget(target) then
                    weight = 0.0
                end
            end

            -- Don't run off and chase threats while we're guarding something
            local memAge = Shared.GetTime() - threat.memory.lastSeenTime
            if brain.lastGuardEntId and brain.lastGuardEntId ~= Entity.invalidId then
                if memAge > kMarineOnGuardChaseThreatTime then
                    weight = 0.0
                end
            end

        end

        return 
        {
            name = name, 
            weight = weight, 
            fastUpdate = true,
            threat = threat,
            perform = kExec.AttackLifeforms
        }
    end, -- ATTACK BIGGEST LIFEFORM THREAT

    function(bot, brain, marine) 
        PROFILE("MarineBrain - AttackStructures")
        -- Log("MarineBrain - AttackStructures")

        local name = kMarineBrainActionTypes[kMarineBrainActionTypes.AttackStructures]
        local teamBrain = GetTeamBrain(marine:GetTeamNumber())
        local sdb = brain:GetSenses()
        local weight = GetMarineActionBaselineWeight( kMarineBrainActionTypes.AttackStructures )
        local structureThreat = nil

        local mainAmmoFrac = sdb:Get("ammoFraction")

        if mainAmmoFrac <= 0.2 or marine:GetHealthFraction() <= 0.2 then
            return kNilAction
        end

        local order = bot:GetPlayerOrder(marine)
        local blocker = bot:GetMotion():GetPathBlocker(marine)
        local blockerMem = blocker and teamBrain:GetMemoryOfEntity(blocker:GetId())

        -- Explicitly attack a structure threat we've been ordered to attack, regardless of the weapon we have
        if order and order:GetType() == kTechId.Attack then

            local mem = teamBrain:GetMemoryOfEntity(order:GetParam())

            if mem and not IsLifeformThreat(mem) and mem.lastSeenLoc == marine:GetLocationName() then

                structureThreat = mem

            end

        elseif blockerMem then

            -- Walled off: the way on is through it, whatever the weapon.
            structureThreat = blockerMem

        elseif not order or order:GetType() == kTechId.Move then
            --We need to check and filter some weapons, as they're drastically less effective against structures
            --HMGs are crap atr structure damage, so don't waste ammo

            local primaryWep = marine:GetWeaponInHUDSlot(1)
            local validStructureAttack = primaryWep and primaryWep:GetMapName() ~= HeavyMachineGun.kMapName

            local nearby = sdb:Get("nearbyStructureThreat")

            if order or not validStructureAttack then
                structureThreat = nearby.tunnel
            else
                structureThreat = nearby.memory
            end

        end

        if not structureThreat then
            return kNilAction
        end

        return 
        {
            name = name,
            weight = weight,
            fastUpdate = true,
            threat = structureThreat,
            perform = kExec.AttackStructures
        }
    end, -- ATTACK BIGGEST STRUCTURE THREAT

    function(bot, brain, marine)

        PROFILE("MarineBrain - AttackBabblers")
        local name = kMarineBrainActionTypes[kMarineBrainActionTypes.AttackBabblers]
        local sdb = brain:GetSenses()
        local weight = 0

        if bot:GetPlayerOrder(marine) then
            return kNilAction
        end

        local babblerData = sdb:Get("nearestBabbler")

        if babblerData and babblerData.entity and sdb:Get("weaponOrPistolReady") then
            local dist = GetBotWalkDistance(babblerData.entity, marine)
            weight = GetMarineActionBaselineWeight( kMarineBrainActionTypes.AttackBabblers )
            --TODO Allow for zero'ing this action if we're low on ammo, or have GL, etc, etc.  ...need smarter contextualizing
        end

        return 
        { 
            name = name, 
            weight = weight, 
            fastUpdate = true,
            babblerData = babblerData,
            perform = kExec.AttackBabblers
        }

    end, -- ATTACK BABBLERS

    function(bot, brain, marine)
        PROFILE("MarineBrain - ReloadPrimaryWeapon")

        local name = kMarineBrainActionTypes[kMarineBrainActionTypes.ReloadPrimaryWeapon]
        local weapon = marine:GetWeaponInHUDSlot(1)
        local s = brain:GetSenses()
        local weight = 0
        local threat

        if weapon ~= nil and weapon:isa("ClipWeapon") and s:Get("ammoFraction") > 0 then

            threat = s:Get("biggestLifeformThreat")

            if threat ~= nil and threat.distance < 15 and ( s:Get("clipFraction") > 0.0 or s:Get('pistolClipFraction') > 0 ) then
            -- threat really close, and we have some ammo or a backup weapon
                weight = 0

            elseif weapon:GetClip() == weapon:GetClipSize() then    --full mag
                weight = 0

            elseif weapon:GetClip() < weapon:GetClipSize() * 0.4 then
                weight = GetMarineActionBaselineWeight( kMarineBrainActionTypes.ReloadPrimaryWeapon )

            elseif not marine:GetIsInCombat() and threat == nil and weapon:GetClip() < weapon:GetClipSize() then
            --Force reload now that we're not in combat, but don't have a full mag
                weight = GetMarineActionBaselineWeight( kMarineBrainActionTypes.ReloadPrimaryWeapon )
                weight = weight * (kMarineBrainActionTypesOrderScale * 2) --Make sure this runs over just about anything else

            end

        end

        return 
        { 
            name = name, 
            weight = weight,
            threat = threat,
            weapon = weapon,
            perform = kExec.ReloadPrimary
        }
    end, -- RELOAD PRIMARY WEAPON

    function(bot, brain, marine)
        PROFILE("MarineBrain - ReloadPistol")

        local name = kMarineBrainActionTypes[kMarineBrainActionTypes.ReloadPistol]
        local sb = brain:GetSenses()
        local weight = 0
        local threat

        local mainAmmoFrac = sb:Get("ammoFraction")
        local pistolAmmoFrac = sb:Get("pistolAmmoFraction")
        local primaryWep = marine:GetWeaponInHUDSlot(1)
        local pistolWep = marine:GetWeapon(Pistol.kMapName)
        
        if pistolWep then

            local pistolClipSize = pistolWep:GetClipSize()
            local pistolCurClip = pistolWep:GetClip()
            local fullMag = pistolCurClip / pistolClipSize == 1

            if marine:GetIsInCombat() and mainAmmoFrac == 0 and pistolAmmoFrac > 0 and not fullMag then 
            --Bingo on main weapon, keep pistol active
                weight = GetMarineActionBaselineWeight( kMarineBrainActionTypes.ReloadPistol )

            elseif not marine:GetIsInCombat() and primaryWep and primaryWep:GetClip() == primaryWep:GetClipSize() and (pistolAmmoFrac > 0 and not fullMag) then     --BOT-FIXME This is dead-locking
            --not in combat, main weapon reloaded and ready, and pistol mag not full
                weight = GetMarineActionBaselineWeight( kMarineBrainActionTypes.ReloadPistol )
                weight = weight * (kMarineBrainActionTypesOrderScale * 2) --Make sure this runs over just about anything else

            end
        end

        return 
        { 
            name = name, 
            weight = weight,
            threat = threat,
            weapon = pistolWep,
            perform = kExec.ReloadPistol
        }
    end, -- RELOAD PISTOL

    function(bot, brain, marine)
        PROFILE("MarineBrain - InterruptObjective")

        -- This thinker returns no valid actions, but will interrupt the bot's current goal
        -- if it is required to react to a high-priority outside action

        local sb = brain:GetSenses()
        local now = Shared.GetTime()
        local lastOrder = bot:GetPlayerOrder(marine)

        local shouldInterrupt = false

        if brain.lastThreatResponseCalcTime + kMarineEvalImmediateThreatTime < now then

            local highThreat = sb:Get("highestThreat")

            local goal = brain.goalAction
            if highThreat.memory and highThreat.threat > kMarineImmediateThreatThreshold
                    and not (goal and goal.name == "RespondToThreats" and goal.threat == highThreat.memory)
                    and not GetIsTooSpentToRespond(brain, marine) then
                shouldInterrupt = true
            end

            brain.lastThreatResponseCalcTime = now

        end

        if IsValid(lastOrder) and lastOrder:GetId() ~= brain.lastOrderId then

            shouldInterrupt = true
            brain.lastOrderId = lastOrder:GetId()

        end

        if shouldInterrupt then
            brain:InterruptCurrentGoalAction()
        end

        return kNilAction

    end, -- INTERRUPT OBJECTIVE FOR HIGH-THREAT MEMORY

    function(bot, brain, marine)
        PROFILE("MarineBrain - Find Medpack")

        local name = kMarineBrainActionTypes[kMarineBrainActionTypes.FindMedpack]
        local marinePos = marine:GetOrigin()
        local weight = 0
        local health = marine:GetHealthFraction()
        local bestDist
        local bestMed

        if health < 1 then
            local meds = GetEntitiesWithinRangeAreVisible( "MedPack", marinePos, 12, true )
            bestDist, bestMed = GetNearestFiltered( marine, meds )

            if bestMed ~= nil then
                weight = GetMarineActionBaselineWeight( kMarineBrainActionTypes.FindMedpack )
            end
        end

        return 
        { 
            name = name, 
            weight = weight,
            bestMed = bestMed,
            perform = kExec.FindMedpack
        }
    end, -- FIND MEDPACK

    function(bot, brain, marine)
        PROFILE("MarineBrain - FindAmmopack")

        local name = kMarineBrainActionTypes[kMarineBrainActionTypes.FindAmmopack]
        local weight = 0.0
        local pos = marine:GetOrigin()
        local s = brain:GetSenses()
        local weapon = marine:GetActiveWeapon()
        local weaponAmmoFrac = s:Get("ammoFraction")
        local bestPack
        local bestDist
        
        --Only check if we have ammo-based weapon, and we might need it
        if weapon ~= nil and weapon:isa("ClipWeapon") and weaponAmmoFrac < 1 then

            local packs = GetEntitiesWithinRange( "AmmoPack", pos, 10 )

            -- Don't go for dropped weapon mags, causes deadlock issues
            local IsPackForWeapon = Lambda [=[args pack; not pack:isa("WeaponAmmoPack")]=]

            bestDist, bestPack = GetNearestFiltered( marine, packs, IsPackForWeapon )

            if bestPack ~= nil then
                weight = GetMarineActionBaselineWeight( kMarineBrainActionTypes.FindAmmopack )
            end
        end

        return 
        { 
            name = name, 
            weight = weight,
            bestPack = bestPack,
            perform = kExec.FindAmmopack
        }
    end, -- FIND AMMOPACK (Also specific weapon ones)

    function(bot, brain, marine)

        PROFILE("MarineBrain - PickupDroppedWeapons")
        local name = kMarineBrainActionTypes[kMarineBrainActionTypes.PickupDroppedWeapons]
        local weight = 0.0
        local haveGoodWeapon = HasGoodWeapon(marine)

		-- don't use GetEntitiesWithinRangeAreVisible due to thrashing
        local marinePos = marine:GetOrigin()
        local srcWeapons = GetEntitiesWithinRange( "ClipWeapon", marinePos, 20 )
        local skipWeapons = brain.skipWeapons
        local now = Shared.GetTime()
        local bestDist, bestGun

        for i = 1, #srcWeapons do
            local ent = srcWeapons[i]

            -- ignore weapons owned by someone already
            local className = ent:GetClassName()
            -- weapons stored by an exo pilot have no parent either and cannot be picked up
            if ent:GetParent() == nil and ent:GetWeaponWorldState()
                    and not (skipWeapons and (skipWeapons[ent:GetId()] or 0) > now) then
                if className == "Shotgun" or
                    className == "GrenadeLauncher" or
                    className == "HeavyMachineGun" or
                    className == "Flamethrower" or
                    (className == "Rifle" and not marine:GetWeaponInHUDSlot(1)) then

                    -- the engine's pickup range is straight-line
                    local dist = marinePos:GetDistance(ent:GetOrigin())
                    if not bestDist or dist < bestDist then
                        bestDist, bestGun = dist, ent
                    end
                end
            end
        end

        if haveGoodWeapon then
            bestGun = nil
        end

        -- dropped jetpacks are picked up with Use, not by touch
        local jetpackDist, jetpack
        if not marine:isa("JetpackMarine") then
            jetpackDist, jetpack = GetNearestFiltered(marine, GetEntitiesWithinRange("Jetpack", marine:GetOrigin(), 20),
                function(ent) return not brain.skipJetpacks or not brain.skipJetpacks[ent:GetId()] end)
        end

        if bestGun ~= nil or jetpack ~= nil then
            weight = GetMarineActionBaselineWeight( kMarineBrainActionTypes.PickupDroppedWeapons )
        end

        return
        {
            name = name, 
            weight = weight,
            bestGun = bestGun,
            bestDist = bestDist,
            jetpack = jetpack,
            jetpackDist = jetpackDist,
            perform = kExec.PickupDroppedWeapons
        }
    end, -- PICKUP DROPPED WEAPONS

    function(bot, brain, marine)
        PROFILE("MarineBrain - ClearCysts")
        -- Log("MarineBrain - ClearCysts")

        local name = kMarineBrainActionTypes[kMarineBrainActionTypes.ClearCysts]
        local sdb = brain:GetSenses()
        local weight = 0

        local cyst = sdb:Get("nearestCyst")

        -- Don't build structures if we've been given an order or we're "on a mission"
        if HasHighPriorityTask(bot, brain, marine) then
            return kNilAction
        end

        --TODO Share one marine-wide "needs resupply" condition (ideally whole-inventory aware) instead of per-action ammo/health thresholds
        if cyst.entity and sdb:Get("attackNearbyCyst") and marine:GetHealthScalar() > 0.2 and sdb:Get("ammoFraction") > 0.2 then
            weight = GetMarineActionBaselineWeight( kMarineBrainActionTypes.ClearCysts )
        end

        return 
        {
            name = name,
            weight = weight,
            fastUpdate = true,
            cyst = cyst,
            perform = kExec.ClearCysts
        }

    end, -- CLEAR CYST

    function(bot, brain, marine)
        PROFILE("MarineBrain - BuildNearbyStructure")

        local name = kMarineBrainActionTypes[kMarineBrainActionTypes.BuildNearbyStructure]
        local sdb = brain:GetSenses()
        local weight = 0

        local buildTarget = sdb:Get("nearbyBuildable")
        local originalTarget = nil
        local buildLocation = nil

        -- Don't build structures if we've been given an order or we're "on a mission"
        if HasHighPriorityTask(bot, brain, marine) then
            return kNilAction
        end

        --limit to inside relevancy range, becuase we don't want a Marine to go clear across the map to build
        --or we're just exploring anyway but not clear across the map
        if buildTarget then

            local numOthers = brain.teamBrain:GetNumOthersAssignedToEntity( marine, buildTarget:GetId() )

            -- if at least two people are already building this structure, ignore it
            if numOthers >= 2 then
                return kNilAction
            end

            local loc = buildTarget:GetLocationName()

            -- Don't have more than 2 bots total building in main base
            if loc == brain.teamBrain.initialTechPointLoc and brain.teamBrain:GetNumOtherBotsWithActionDetails(bot, name, "buildLocation", loc) >= 2 then
                return kNilAction
            end

            if loc then
            --Note: if this ever fails the condition, we've either got a really screwy bug, or it's a map issue

                local power = GetPowerPointForLocation(loc)

                if power and not power:GetIsBuilt() and power:GetIsSocketed() then
                    originalTarget = buildTarget
                    buildTarget = power
                end

            end

            weight = GetMarineActionBaselineWeight( kMarineBrainActionTypes.BuildNearbyStructure )
            buildLocation = loc

        end

        return
        {
            name = name,
            weight = weight,
            target = buildTarget,
            originalTarget = originalTarget,
            buildLocation = buildLocation,
            perform = kExec.BuildNearbyStructure
        }

    end,

    function(bot, brain, marine)
        PROFILE("MarineBrain - WeldNearest")

        local name = kMarineBrainActionTypes[kMarineBrainActionTypes.WeldNearest]
        local sdb = brain:GetSenses()
        local weight = 0
        local weldTarget = nil

        if bot:GetPlayerOrder(marine) then
            return kNilAction
        end

        if sdb:Get("welder") ~= nil then

            weldTarget = sdb:Get("nearbyWeldable")

            -- Continue welding
            if weldTarget ~= nil and weldTarget:GetArmorScalar() < 0.9999 then
                weight = GetMarineActionBaselineWeight( kMarineBrainActionTypes.WeldNearest )
            else
            -- clear our "last welded target" once we stop
                brain.lastWeldTargetId = nil
            end

        end

        return
        {
            name = name,
            weight = weight,
            weldTarget = weldTarget,
            perform = kExec.WeldNearest
        }
    end, -- WELD NEAREST WELDABLE TARGET

    --BOT-TODO Add Buy HandGrenades and/or Mine(s)
    
    function(bot, brain, marine)
        PROFILE("MarineBrain - MountExosuit")

        local name = kMarineBrainActionTypes[kMarineBrainActionTypes.MountExosuit]
        local sdb = brain:GetSenses()

        local data = sdb:Get("nearestExosuit")
        local exo = data.exo
        local exoDist = data.distance
        local weight = 0
        
        --Only jump in Exosuits that are "Safe" (ownership expired), or we already own
        if exo and not HasGoodWeapon(marine) and (exo:GetOwner() == nil or exo:GetOwner() == marine:GetId() ) then
            weight = GetMarineActionBaselineWeight( kMarineBrainActionTypes.MountExosuit )
        end
        
        return 
        { 
            name = name, 
            weight = weight,
            exo = exo,
            perform = kExec.MountExosuit
        }

    end, -- MOUNT EXO

    --[[ 
    function(bot, brain)
        return 
        { 
            name = "debug idle", 
            weight = 0.0,
            perform = 
                function(move)
                -- Do a jump..for fun
                    move.commands = AddMoveCommand(move.commands, Move.Jump)
                    bot:GetMotion():SetDesiredViewTarget(nil)
                    bot:GetMotion():SetDesiredMoveTarget(nil)
                end
        }
    end,
    --]]

}

------------------------------------------
--  Active threats - ie. they can hurt you
--  Only load balance if we cannot see the target
------------------------------------------
-- GetAttackUrgency and GetStructureAttackUrgency run once per remembered
-- enemy per marine bot per brain tick and used to rebuild their urgency
-- tables on every call. The thresholds are constant, so the tables are built
-- once; entries are { numOthersThreshold, crowdedUrgency, urgency }.
local function GetUrgencyValue(entry, numOthers)
    return numOthers >= entry[1] and entry[2] or entry[3]
end

local kMarineActiveUrgencies =
    {
        [kMinimapBlipType.Onos] =       { 4, 0.1, 7.0 },
        [kMinimapBlipType.Fade] =       { 3, 0.1, 6.0 },
        [kMinimapBlipType.Lerk] =       { 2, 0.1, 5.0 },
        [kMinimapBlipType.Skulk] =      { 2, 0.1, 4.0 },
        [kMinimapBlipType.Gorge] =      { 2, 0.1, 3.0 },
        [kMinimapBlipType.Whip] =       { 2, 0.1, 3.0 },
        [kMinimapBlipType.Hydra] =      { 2, 0.1, 2.0 },
        [kMinimapBlipType.Drifter] =    { 1, 0.1, 1.0 },
    }

local kMarineWoundedValue =
    {
        [kMinimapBlipType.Onos] =       4.0,
        [kMinimapBlipType.Fade] =       4.0,
        [kMinimapBlipType.Lerk] =       3.5,
        [kMinimapBlipType.Gorge] =      3.0,
    }
local kMarineFocusFireHealth = 0.5

local kMarinePassiveUrgencies =
    {
        [kMinimapBlipType.Drifter] =            { 2, 0.2, 0.98 },
    }

-- Structure urgencies do not depend on numOthers at all.
local kMarineStructureUrgencies =
    {
    --See....here's the problem...Crag near Hive, yeah, high prio, crag at forward-base...not so much
    --  e.g. Crag at forward-base with Tunnel ...Tunnel must die ...crag by itself...meh, etc, etc
    --XXXX Perhaps find the centroid of all found structures (clustered?), and then derives a weight-bias accordingly to set-combos?
        [kMinimapBlipType.Crag] =               0.95,
        [kMinimapBlipType.Hive] =               1.5,
        [kMinimapBlipType.Harvester] =          0.9,
        [kMinimapBlipType.Whip] =               0.89,
        [kMinimapBlipType.Shell] =              0.6,
        [kMinimapBlipType.Veil] =               0.6,
        [kMinimapBlipType.Spur] =               0.6,
        [kMinimapBlipType.Shade] =              0.5,
        [kMinimapBlipType.Shift] =              0.5,
        [kMinimapBlipType.TunnelEntrance] =     1.2,
        [kMinimapBlipType.Egg] =                0.4,
        [kMinimapBlipType.Embryo] =             0.385,  --Player-Eggs slightly lower, as we don't want Bots being assholes, now do we?
    }

local activeUrgencies =
    {
        [kMinimapBlipType.Onos] =    7.0,
        [kMinimapBlipType.Fade] =    6.0,
        [kMinimapBlipType.Lerk] =    5.0,
        [kMinimapBlipType.Skulk] =   4.0,
        [kMinimapBlipType.Gorge] =   3.0,
        [kMinimapBlipType.Whip] =    3.0,
        [kMinimapBlipType.Hydra] =   2.0,
        [kMinimapBlipType.Drifter] = 1.0,
    }

local urgentResponders =
{
    [kMinimapBlipType.Onos]  = 4,
    [kMinimapBlipType.Fade]  = 3,
    [kMinimapBlipType.Lerk]  = 2,
    [kMinimapBlipType.Skulk] = 2,
    [kMinimapBlipType.Gorge] = 2,
    [kMinimapBlipType.Whip]  = 2,
}

local function GetStructureAttackUrgency(bot, player, mem)

    local teamBrain = bot.brain.teamBrain

    -- See if we know whether if it is alive or not
    local target = Shared.GetEntity(mem.entId)
    if not HasMixin(target, "Live") or not target:GetIsAlive() or (HasMixin(target, "Team") and target:GetTeamNumber() == bot:GetTeamNumber()) then
        return nil
    end

    --BOT-TODO Devise formula to denote if Bot can see or not  ...cloak % or similar compared to 0-1 velocity or some such
    -- ...don't forget some Alien structures CAN move
    -- a hive sits on a known tech point, so a shade does not hide it
    if not target:isa("Hive") and HasMixin(target, "Cloakable") and target:GetCloakFraction() >= 1 then -- GetIsCloaked uses a Player-based max of 88%
    --target is completely cloaked and not moving, ignore it
        return nil
    end

    --[[
    --McG: removed this for now, as it just adds fuckery that's just not needed. More robust solution required

    -- for load-balancing
    local numOthers = teamBrain:GetNumAssignedTo( mem,
        function(otherId)
            if otherId ~= player:GetId() and player:GetDistance(mem.lastSeenPos) < 30 then
                return true
            end
            return false
        end
    )
    --]]

    local urgencies = kMarineStructureUrgencies

    if urgencies[ mem.btype ] ~= nil then

        local dist = GetBotWalkDistance(player, target)

        -- no distance falloff: a harvester next to the marine must not outscore a hive that is still growing
        if target:isa("Hive") and not target:GetIsBuilt() then
            return kHivePush.freshUrgency, dist
        end

        local closeBonus = 0

        if target.GetHealthScalar then
            closeBonus = closeBonus + (1 - target:GetHealthScalar()) * 1.5
        end

        if dist < 20 then
            -- if passive target, then make sure they're all "equal" close bonus so that a marine bot will
            -- much more likely hit a Hive instead of a Harvester, etc. but still prioritize relevanit targets
            -- rather than ones across the map...
            -- Should be under min of active targets (players) so they fight them first.
            if dist < 8 and target:isa("Whip") then
                closeBonus = closeBonus * 2 + 5.0
            else    
                closeBonus = closeBonus + 0.3
            end
        end

        if mem.btype == kMinimapBlipType.TunnelEntrance then
            local origin = target:GetOrigin()
            local teamNumber = player:GetTeamNumber()
            if #GetEntitiesForTeamWithinRange("Extractor", teamNumber, origin, kTunnelNearOursRange) > 0 or
                #GetEntitiesForTeamWithinRange("PhaseGate", teamNumber, origin, kTunnelNearOursRange) > 0 then
                closeBonus = closeBonus + 0.5
            end
        end

        local urgency = (urgencies[ mem.btype ] + closeBonus) * kStructureUrgencyFalloffDist / (kStructureUrgencyFalloffDist + dist)
        return urgency, dist

    end

    return 0    --Unknown / Not tracked

end

--[[
McG: We do need _some_ kind of sorting / prioritization for Lifeforms! For example, lifeform attack self SHOULD be higher priority than
one that's retreating, or one that's not attacking us. E.g. Fresh Onos with gorge support vs retreating Lerk. Basically, in an ideal sense
MarineBots need to understand "Something is coming towards me VS Something is running away". So, some linear algerbra and velocity checks, etc.
(with lots of early-out bailing possibilities/constraints).
--]]
local function GetAttackUrgency(bot, player, mem)

    local now = Shared.GetTime()
    local teamBrain = bot.brain.teamBrain

    -- See if we know whether if it is alive or not
    local target = Shared.GetEntity(mem.entId)
    if not HasMixin(target, "Live") or not target:GetIsAlive() or (target.GetTeamNumber and target:GetTeamNumber() == bot:GetTeamNumber()) then

        -- Gone, dead or now friendly: this is the only place the id is known
        -- to be finished with, so evict it here or the map keeps every target
        -- the bot ever weighed for the rest of the round.
        if mem.entId and bot.brain.lastTargetCloakTimes[mem.entId] then
            bot.brain.lastTargetCloakTimes[mem.entId] = nil
        end

        return nil
    end

    -- an idle drifter under a shade hive is always fully cloaked; one a marine has in sight is fair game
    local isCloakable = HasMixin(target, "Cloakable") and not (target:isa("Drifter") and target:GetIsSighted())
    local isPartiallyCloaked =  isCloakable and target:GetCloakFraction() > 0.5 -- 5.2 is non-celerity sneak speed for skulks
    local isFullyCloaked = isCloakable and target:GetCloakFraction() > 0.8
    if isFullyCloaked then
        return nil -- Super slow movement
    elseif isPartiallyCloaked then
        local lastTimeCloak = bot.brain.lastTargetCloakTimes[target:GetId()] or 0
        local timeSinceLastCloak = now - lastTimeCloak
        if timeSinceLastCloak < bot.brain.kCloakDelayTime then
            return nil
        end
    elseif isCloakable then -- Update last time uncloaked
        -- Only a Cloakable target can ever read this back, so do not keep an
        -- entry for every entity the bot has ever considered attacking.
        bot.brain.lastTargetCloakTimes[target:GetId()] = now
    end

    local dist = GetBotWalkDistance(player, mem.lastSeenPos, mem.lastSeenLoc)

    -- for load-balancing
    local numOthers = dist < 30 and teamBrain:GetNumOthersAssignedToEntity(player, mem.entId) or 0

    -- Closer --> more urgent

    local closeBonus = 0

    ------------------------------------------
    -- Passives - not an immediate threat, but attack them if you got nothing better to do
    ------------------------------------------
    local passiveEntry = kMarinePassiveUrgencies[ mem.btype ]

    if bot.brain.debug and passiveEntry then
        if mem.btype == kMinimapBlipType.Hive then
            Print("got Hive, urgency = %f", GetUrgencyValue(passiveEntry, numOthers))
        end
    end


    local woundedValue = kMarineWoundedValue[ mem.btype ]
    local healthScalar = target.GetHealthScalar and target:GetHealthScalar() or 1
    closeBonus = closeBonus + (1 - healthScalar) * (woundedValue or 1)

    if passiveEntry ~= nil then

        if dist < 20 then
            -- if passive target, then make sure they're all "equal" close bonus so that a marine bot will
            -- much more likely hit a Hive instead of a Harvester, etc. but still prioritize relevanit targets
            -- rather than ones across the map...
            -- Should be under min of active targets (players) so they fight them first.
            closeBonus = closeBonus + 0.3
        end


        return GetUrgencyValue(passiveEntry, numOthers) + closeBonus
    end

    -- Optimization: we only need to do visibilty check if the entity type is active
    -- So get the table first with 0 others
    local activeEntry = kMarineActiveUrgencies[ mem.btype ]

    if activeEntry then
        if GetIsIgnoredUnreachable(bot.brain, mem) then
            return nil
        end
        if BotPathing_GetIsBehindFloor(player, mem.lastSeenPos) and not bot:GetBotCanSeeTarget(target) then
            return nil
        end

        -- For nearby active threads, respond no matter what - regardless of how many others are around
        if dist < 15 or player:GetIsInCombat() or (woundedValue and healthScalar < kMarineFocusFireHealth) then
            numOthers = 0
        end

        -- local maxResponders = (urgentResponders[ mem.btype ] or 1) + (mem.threat > 1.0 and 1 or 0)
        -- local urgency = numOthers < maxResponders and activeUrgencies[ mem.btype ] or 0.1

        if player.lastAttackerId == mem.entId and player.GetCurrentAttacker and player:GetCurrentAttacker() then
            closeBonus = closeBonus + 3.0
        end

        if teamBrain:GetIsAssignedToEntity(player, mem.entId) then
            closeBonus = closeBonus + 1.0
        end

        if dist < 20 then
            -- Do not modify numOthers here
        
            if target:isa("Whip") and dist < 8 then
                closeBonus = closeBonus * 2 + 10.0 -- way too close to a whip!
            else    
                closeBonus = closeBonus + 10/math.max(1.0, dist)
            end

        end

        -- return urgency + closeBonus + mem.threat

        return GetUrgencyValue(activeEntry, numOthers) + closeBonus + mem.threat

    end
    
    return nil

end

------------------------------------------
--  Team-scope senses
--
--  These depend on the team and nothing else, so every marine on the team used
--  to compute the same answer for itself, once per think. Registered here at
--  module scope - AddTeamSense asserts on a duplicate name, and
--  CreateMarineBrainSenses runs once per bot.
------------------------------------------

-- Sentinel: TeamBrain:GetTeamSense re-evaluates anything that returns nil,
-- since nil cannot be told apart from "not evaluated yet". comPingElapsed
-- legitimately has no value most of the time, so it stores false and the
-- per-bot sense below converts it back to nil for its four callers.
local kNoValue = false

AddTeamSense("exoCounts", function(teamBrain, teamNumber)

    local numRailgunExos = 0
    local numMinigunExos = 0

    for _, ent in ipairs(GetEntitiesForTeam("Exo", teamNumber)) do
        if ent:GetHasRailgun() then
            numRailgunExos = numRailgunExos + 1
        elseif ent:GetHasMinigun() then
            numMinigunExos = numMinigunExos + 1
        end
    end

    return { railguns = numRailgunExos, miniguns = numMinigunExos, total = numRailgunExos + numMinigunExos }

end)

AddTeamSense("comPingElapsed", function(teamBrain, teamNumber)

    local pingTime = GetGamerules():GetTeam(teamNumber):GetCommanderPingTime()

    if pingTime > 0 and pingTime ~= nil and pingTime >= GetGamerules():GetGameStartTime() and pingTime < Shared.GetTime() then
        return Shared.GetTime() - pingTime
    else
        return kNoValue
    end

end)

------------------------------------------
--  Build the senses database
------------------------------------------

local advancedArmoryScratch = {}
local nearbyCystScratch = {}
local nearbyBabblerScratch = {}

function CreateMarineBrainSenses()

    local s = BrainSenses()
    s:Initialize()

    s:Add("clipFraction", 
        function(db, marine)
            local weapon = marine:GetWeaponInHUDSlot(1)
            if weapon ~= nil then
                if weapon:isa("ClipWeapon") then
                    return weapon:GetClip() / weapon:GetClipSize()
                else
                    return 1.0
                end
            else
                return 0.0
            end
        end)

    -- Team-scope: computed once per team per tick, see AddTeamSense above.
    s:Add("exoCounts", function(db, marine)
        return GetTeamBrain(marine:GetTeamNumber()):GetTeamSense("exoCounts")
    end)
        
    s:Add("pistolClipFraction",
        function(db, marine)
            local weapon = marine:GetWeapon(Pistol.kMapName)
            if weapon ~= nil then
                if weapon:isa("ClipWeapon") then
                    return weapon:GetClip() / weapon:GetClipSize()
                else
                    return 1.0
                end
            else
                return 0.0
            end
        end)

    s:Add("ammoFraction", 
        function(db, marine)
            -- Log("MarinBrain:Senses:ammoFraction")
            local weapon = marine:GetWeaponInHUDSlot(1)
            -- Log("    weapon: %s", weapon)
            local mag = 0
            if weapon ~= nil then
                if weapon:isa("ClipWeapon") then
                    mag = weapon:GetAmmo() / weapon:GetMaxAmmo()
                else
                    mag = 1.0
                end
            else
                mag = 0.0
            end
            -- Log("   mag: %s", mag)
            return mag
        end)

    s:Add("pistolAmmoFraction", 
        function(db, marine)
            local weapon = marine:GetWeapon(Pistol.kMapName)
            if weapon then
                return weapon:GetAmmo() / weapon:GetMaxAmmo()
            end
            return 0
        end)

    s:Add("welder", 
        function(db, marine)
            return marine:GetWeapon( Welder.kMapName )
        end)

    s:Add("welderReady", 
        function(db, marine)
            return marine:GetActiveWeapon():GetMapName() == Welder.kMapName
        end)

    s:Add("weaponReady", 
        function(db, marine)
            return db:Get("ammoFraction") > 0
        end)

    s:Add("weaponOrPistolReady", 
        function(db, marine)
            return db:Get("ammoFraction") > 0 or db:Get("pistolAmmoFraction") > 0
        end)
    
    s:Add("biggestLifeformThreat", 
        function(db, marine)
            PROFILE("MarineBrain - biggestLifeformThreat")

            local teamBrain = GetTeamBrain( marine:GetTeamNumber() )
            local enemyTeam = GetEnemyTeamNumber( marine:GetTeamNumber() )

            local maxUrgency, maxMem = 0.0, nil

            for _, mem in teamBrain:IterMemoriesNearLocation(marine:GetLocationName(), enemyTeam) do

                if IsLifeformThreat(mem) then

                    local urgency = GetAttackUrgency(db.bot, marine, mem)

                    if urgency and urgency > maxUrgency then
                        maxUrgency = urgency
                        maxMem = mem
                    end

                end
            end

            if maxMem ~= nil then
                if db.bot.brain.debug then
                    Print("max mem type = %s", EnumToString(kMinimapBlipType, maxMem.btype))
                end
                --dist = marine:GetEyePos():GetDistance(maxMem.lastSeenPos)

                LogConditional(gBotDebug:Get("target_prio"), "Bot Target: %s", EnumToString(kMinimapBlipType, maxMem.btype))
                
                local dist = GetPhaseDistanceForMarine( marine, maxMem.lastSeenPos, db.bot.brain.lastGateId )
                return 
                {
                    urgency = maxUrgency, 
                    memory = maxMem, 
                    distance = dist
                }
            else
                return nil
            end
        end)

    s:Add("biggestStructureThreat", 
        function(db, marine)
            local teamNumber = marine:GetTeamNumber()
            local memories = GetTeamMemories( teamNumber )  --Memories? Or IN Range?
            local hasPhaseLink = #GetEntitiesForTeam("PhaseGate", teamNumber) >= 2
            local p0Dist, p0
            if hasPhaseLink then
                p0Dist, p0 = FindNearestPhaseGate( marine, db.bot.brain.lastGateId )
            end

            local teamBrain = db.bot.brain.teamBrain
            local homeBarred = GetIsBarredFromHome(teamBrain, marine)
            -- a lane of holders only would never take a hive
            local leavesHives = teamBrain:GetLaneRole(marine) == "hold" and teamBrain:GetLaneHasPusher(teamBrain:GetLane(marine))

            local maxUrgency, maxMem
            for _, mem in ipairs(memories) do

                -- Don't even consider players for structure threat
                local shouldIgnore = (mem.btype >= kMinimapBlipType.Skulk and mem.btype <= kMinimapBlipType.Gorge)
                    or mem.btype == kMinimapBlipType.Infestation
                    or mem.btype == kMinimapBlipType.InfestationDying
                    or homeBarred and teamBrain:GetIsHomeGuarded(mem.lastSeenLoc, mem.btype)
                    or leavesHives and kHivePush.GetIsBuiltHive(mem)
                    or mem.btype ~= kMinimapBlipType.Hive and teamBrain:GetIsInOtherLane(marine, mem.lastSeenLoc)

                if not shouldIgnore and Shared.GetEntity(mem.entId) then
                    local urgency, dist = GetStructureAttackUrgency( db.bot, marine, mem )
                    -- the phase query cannot raise the urgency, so skip it for entries that already lost
                    if dist and (maxUrgency == nil or urgency > maxUrgency) then
                        if hasPhaseLink and dist > kMarineTakeTerritoryRange then
                            dist = GetPhaseDistanceWithNearestGate( marine, mem.lastSeenPos, p0Dist, p0 )
                        end
                        if dist <= kMarineTakeTerritoryRange then
                            maxUrgency = urgency
                            maxMem = mem
                        end
                    end
                end

            end

            if maxMem ~= nil then
                if db.bot.brain.debug then
                    Print("max mem type = %s", EnumToString(kMinimapBlipType, maxMem.btype))
                end
                --dist = marine:GetEyePos():GetDistance(maxMem.lastSeenPos)

                LogConditional(gBotDebug:Get("target_prio"), "Bot Target: %s", EnumToString(kMinimapBlipType, maxMem.btype))
                
                local dist = GetPhaseDistanceWithNearestGate( marine, maxMem.lastSeenPos, p0Dist, p0 )

                return
                {
                    urgency = maxUrgency,
                    memory = maxMem,
                    distance = dist
                }
            end

            return nil
        end)

    s:Add("nearbyStructureThreat",
        function(db, marine)

            local teamBrain = GetTeamBrain(marine:GetTeamNumber())
            local enemyTeam = GetEnemyTeamNumber(marine:GetTeamNumber())
            local locationName = marine:GetLocationName()
            local origin = marine:GetOrigin()

            local bestWeight = 0.0
            local bestMem = nil
            local bestTunnelWeight = 0.0
            local bestTunnel = nil

            for _, mem in teamBrain:IterMemoriesNearLocation(locationName, enemyTeam) do
                if mem.lastSeenLoc == locationName or origin:GetDistanceSquared(mem.lastSeenPos) < kNearbyStructureRange * kNearbyStructureRange then
                    local urgency = GetStructureAttackUrgency(db.bot, marine, mem)

                    if urgency and urgency > bestWeight then
                        bestWeight = urgency
                        bestMem = mem
                    end

                    if urgency and mem.btype == kMinimapBlipType.TunnelEntrance and urgency > bestTunnelWeight then
                        bestTunnelWeight = urgency
                        bestTunnel = mem
                    end
                end
            end

            return { memory = bestMem, tunnel = bestTunnel }
        end)


    s:Add("highestThreat",
        function(db, marine)

            local teamBrain = GetTeamBrain(marine:GetTeamNumber())
            local enemyTeam = GetEnemyTeamNumber(marine:GetTeamNumber())

            -- BOT-TODO: sort TeamBrain memories based on team index
            local memories = teamBrain:GetMemories()
            local bestWeight = 0.01
            local bestThreat = 0.0
            local bestMemory = nil
            local homeBarred = GetIsBarredFromHome(teamBrain, marine)

            -- base structure bites score 1.5 and up and are answered from anywhere
            local kFarResponseThreat = 1.5
            local kMinResponseUtility = 0.6
            local kFarResponseDist = 80

            local hasPhaseLink = #GetEntitiesForTeam("PhaseGate", marine:GetTeamNumber()) >= 2
            local p0Dist, p0
            if hasPhaseLink then
                p0Dist, p0 = FindNearestPhaseGate( marine, db.bot.brain.lastGateId )
            end

            -- basic filtering for threats this bot can respond to
            local function Consider(mem)
                local target = Shared.GetEntity(mem.entId)
                if target and mem.team == enemyTeam and mem.threat > 0.0
                        and not (homeBarred and teamBrain:GetIsHomeGuarded(mem.lastSeenLoc or target:GetLocationName(), mem.btype)) then

                    local utility = EstimateBotResponseUtility(marine, target)
                    -- a field structure dies before a marine from across the map arrives, and he would hold its slot
                    if mem.threat < kFarResponseThreat and utility < kMinResponseUtility
                            and not teamBrain:GetIsHomeLocation(mem.lastSeenLoc or target:GetLocationName())
                            and not (hasPhaseLink and
                                GetPhaseDistanceWithNearestGate(marine, mem.lastSeenPos, p0Dist, p0) <= kFarResponseDist) then
                        return
                    end

                    local responseWeight = mem.threat * utility

                    -- own assignment excluded, or the threat a bot is already answering always scores below the next one
                    local attackers = teamBrain:GetNumOthersAssignedToEntity(marine, mem.entId)
                    local responders = teamBrain:GetNumOthersAssignedToEntity(marine, "respond-" .. mem.entId)
                    local idealResponders = math.ceil(mem.threat)

                    -- prioritize responding to threats that aren't currently being responded to by a friendly
                    responseWeight = responseWeight * (1.0 - (attackers + responders) / idealResponders)

                    if responseWeight > bestWeight and IsLifeformThreat(mem)
                            and (GetIsIgnoredUnreachable(db.bot.brain, mem)
                                or BotPathing_GetIsBehindFloor(marine, mem.lastSeenPos) and not db.bot:GetBotCanSeeTarget(target)) then
                        responseWeight = 0
                    end

                    if responseWeight > bestWeight then
                        bestWeight = responseWeight
                        bestThreat = mem.threat
                        bestMemory = mem
                    end

                end
            end

            for _, mem in ipairs(memories) do
                Consider(mem)
            end
            for _, mem in pairs(teamBrain.babblerThreats) do
                Consider(mem)
            end

            return { memory = bestMemory, threat = bestThreat }
        end)

    s:Add("nearestArmory", 
        function(db, marine)
            PROFILE("MarineBrain - GetNearestArmory")

            local teamBrain = db.bot.brain.teamBrain

            local dist, armory = FilterNearestMarineEntity(marine, teamBrain.teamArmories, db.lastNearestArmoryId, db.bot.brain.lastGateId)

            if armory ~= nil then
                db.lastNearestArmoryId = armory:GetId()
            end

            return
            {
                armory = armory,
                distance = dist
            }

        end)
    
    s:Add("nearbyArmory", 
        function(db, marine)
            PROFILE("MarineBrain - GetNearbyArmory")

            ---@type MarineTeamBrain
            local teamBrain = db.bot.brain.teamBrain

            local dist, armory = FilterNearbyMarineEntity(marine, teamBrain.teamArmories, db.lastNearbyArmory, db.bot.brain.lastGateId)

            if armory ~= nil then 
                db.lastNearbyArmory = armory:GetId()
            end

            return
            {
                armory = armory,
                distance = dist
            }

        end)

    s:Add("nearbyAdvancedArmory",
        function(db, marine)
            PROFILE("MarineBrain - GetNearbyAdvancedArmory")

            ---@type MarineTeamBrain
            local teamBrain = db.bot.brain.teamBrain

            -- filter only advanced armories
            local armories = advancedArmoryScratch
            table.clear(armories)

            for i = 1, #teamBrain.teamArmories do
                local entId = teamBrain.teamArmories[i]
                local mem = teamBrain:GetMemoryOfEntity(entId)

                if mem and mem.btype == kMinimapBlipType.AdvancedArmory then
                    armories[#armories + 1] = entId
                end
            end

            local dist, armory = FilterNearbyMarineEntity( marine, armories, db.lastNearestAdvArmoryId, db.bot.brain.lastGateId )

            if armory ~= nil then
                db.lastNearestAdvArmoryId = armory:GetId()
            end

            return
            {
                armory = armory,
                distance = dist
            }

        end)
            
    s:Add("nearestHuman", 
        function(db, marine)
            local teamNumber = marine:GetTeamNumber()
            local dist, targetPlayer

            for _, player in ientitylist(Shared.GetEntitiesWithClassname("Player")) do
                if player:GetTeamNumber() == teamNumber and not player:GetIsVirtual() and player:GetAFKTime() < kBotGuardMaxAFKTime and player:GetIsAlive() and not player:isa("Commander") then
                    --local dist,_ = GetPhaseDistanceForMarine( marine, player, db.bot.brain.lastGateId )
                    local playerDist = GetBotWalkDistance( marine, player )
                    if playerDist ~= nil and (dist == nil or playerDist < dist) then
                        dist = playerDist
                        targetPlayer = player
                    end
                end
            end

            return 
            {
                player = targetPlayer, 
                distance = dist
            }
        end)
            
    s:Add("nearestAdvancedArmory",
        function(db, marine)

            local armories = GetEntitiesForTeam( "Armory", marine:GetTeamNumber() )

            local dist, armory = GetMinTableEntry( armories,
                function(armory)
                    assert( armory ~= nil )
                    if armory:GetTechId() == kTechId.AdvancedArmory and armory:GetIsBuilt() and armory:GetIsPowered() then
                        local dist,_ = GetPhaseDistanceForMarine( marine, armory, db.bot.brain.lastGateId )

                        -- Weigh our previous nearest a bit better, to prevent thrashing
                        if armory:GetId() == db.lastNearestAdvancedArmoryId then
                            return dist * 0.9
                        else
                            return dist
                        end
                    end
                end)

            if armory ~= nil then
                db.lastNearestAdvancedArmoryId = armory:GetId()
            end

            return
            {
                armory = armory,
                distance = dist
            }

        end)

    s:Add("nearestExoProto",
        function(db, marine)

            local protos = GetEntitiesForTeam( "PrototypeLab", marine:GetTeamNumber() )

            local dist, proto = GetMinTableEntry( protos,
                function(proto)
                    assert( proto ~= nil )
                    if proto:GetTechId() == kTechId.ExosuitPrototypeLab and proto:GetIsBuilt() and proto:GetIsPowered() then
                        local dist,_ = GetPhaseDistanceForMarine( marine, proto, db.bot.brain.lastGateId )

                        -- Weigh our previous nearest a bit better, to prevent thrashing
                        if proto:GetId() == db.lastNearestExoProtoId then
                            return dist * 0.9
                        else
                            return dist
                        end
                    end
                end)

            if proto ~= nil then
                db.lastNearestExoProtoId = proto:GetId()
            end

            return
            {
                proto = proto,
                distance = dist
            }

        end)

    s:Add("nearestFriendlyMarine",
        function(db, marine)

            local marinePos = marine:GetOrigin()
            local teamNumber = marine:GetTeamNumber()
            local friends = GetEntitiesAliveForTeamWithinRange( "Marine", teamNumber, marinePos, kMarineSquadSearchDist )
            local stations = GetEntitiesAliveForTeam( "CommandStation", teamNumber )
            local teamBrain = db.bot.brain.teamBrain
            local lane = teamBrain:GetLane(marine)

            for _, friend in ipairs(friends) do
                if GetIsActiveHuman(friend, kMarineBuddyHumanAFKTime) and
                        (friend:GetOrigin() - marinePos):GetLength() < kMarineSquadAloneDist then
                    return {}
                end
            end

            -- walk distance, not straight line (other floors), and nobody idling or restocking in base
            local dist, friend = GetMinTableEntry( friends,
                function(friend)
                    -- humans get no bot shadow
                    if friend == marine or not friend:GetIsVirtual() or teamBrain:GetLane(friend) ~= lane then
                        return nil
                    end
                    for _, cs in ipairs(stations) do
                        if (cs:GetOrigin() - friend:GetOrigin()):GetLength() < kMarineSquadBaseDist then
                            return nil
                        end
                    end
                    local walkDist = GetBotWalkDistance( marine, friend )
                    if walkDist and walkDist <= kMarineSquadSearchDist then
                        return walkDist
                    end
                end)

            return
            {
                marine = friend,
                distance = dist
            }

        end)

    s:Add("nearestExo",
        function(db, marine)

            local exos = GetEntitiesForTeam( "Exo", marine:GetTeamNumber())

            local dist, exo = GetMinTableEntry( exos,
                function(exo)
                    local dist,_ = GetBotWalkDistance( marine, exo )

                    return dist
                end)

            return
            {
                exo = exo,
                distance = dist
            }

        end)

    s:Add("nearestExosuit", 
        function(db, marine)

            local teamNumber = marine:GetTeamNumber()
            local lastGateId = db.bot.brain.lastGateId
            local dist, exo

            for _, exosuit in ientitylist(Shared.GetEntitiesWithClassname("Exosuit")) do
                if exosuit:GetTeamNumber() == teamNumber and exosuit:GetIsValidRecipient(marine) and exosuit:GetHealthScalar() > 0.8 then
                    local exoDist,_ = GetPhaseDistanceForMarine( marine, exosuit, lastGateId )

                    -- Weigh our previous nearest a bit better, to prevent thrashing
                    if exosuit:GetId() == db.lastNearestExoId then
                        exoDist = exoDist * 0.9
                    end

                    if exoDist ~= nil and (dist == nil or exoDist < dist) then
                        dist = exoDist
                        exo = exosuit
                    end
                end
            end

            if exo ~= nil then 
                db.lastNearestExoId = exo:GetId() 
            end
            
            return 
            {
                exo = exo, 
                distance = dist
            }

        end)

    s:Add("nearestPower", function(db, marine)

            local bestDist = 1000
            local bestPower = nil

            local nearby = GetLocationGraph():GetDirectPathsForLocationName( marine:GetLocationName() )

            for _, power in ientitylist(Shared.GetEntitiesWithClassname("PowerPoint")) do

                if nearby and nearby:Contains(power:GetLocationName()) then
                    local dist = GetBotWalkDistance(marine, power)

                    if dist < bestDist then
                        bestDist = dist
                        bestPower = power
                    end
                end
            end

            return {entity = bestPower, distance = bestDist}
            end)

    s:Add("nearbyWeldable", function(db, marine)

        local teamBrain = GetTeamBrain(marine:GetTeamNumber())

        local memories = teamBrain:GetMemoriesAtLocation(marine:GetLocationName(), marine:GetTeamNumber())

        local bestWeight = 0.0 -- filter out almost-completely finished structures
        local bestWeldable = nil

        for _, mem in ipairs(memories) do
            local ent = Shared.GetEntity(mem.entId)

            if ent and HasMixin(ent, "Weldable") and ent ~= marine then
                --Players can be welded but not built /shrug
                if ent:GetCanBeWelded(marine) and ( not ent.GetIsBuilt or ent:GetIsBuilt() ) then

                    --No point in welding something that's actively infested, skip it. Unless it's health is below X%
                    local healthScalar = (ent.isCorroded and ent:GetHealthFraction()) or (ent:GetArmorScalar())

                    -- prioritize welding the most damaged target that doesn't already have a welder working on it
                    local weight = (1.0 - healthScalar) * math.max(0.0, (1.5 - teamBrain:GetNumOthersAssignedToEntity(marine, mem.entId)))
                    -- weld players before welding structures
                    weight = weight * (ent:isa("Player") and 1.5 or 1.0)
                    weight = weight * (mem.entId == db.bot.brain.lastWeldTargetId and 3.0 or 1.0) -- prioritize finishing the last weldable target

                    if weight > bestWeight then
                        bestWeight = weight
                        bestWeldable = ent
                    end
                end

            end
        end

        return bestWeldable

    end)
            
    s:Add("nearestBuildable",
        function(db, marine)
            PROFILE("MarineBrain - GetNearestBuildable")

            local targets = (GetEntitiesWithMixinForTeam("Construct", marine:GetTeamNumber()))

            local dist, target = GetMinTableEntry( targets,
                function(target)
                    assert( target ~= nil )
                    -- we exclude power points here because they could be unsocketed and therefore unbuildable
                    if not target:GetIsBuilt() and not target:isa("PowerPoint") then
                        local teamBrain = GetTeamBrain(marine:GetTeamNumber())

                        -- Don't go build structures that are already under construction
                        if teamBrain:GetNumAssignedToEntity(target:GetId()) >= 1 then
                            return 9999.0
                        end

                        local dist,_ = GetPhaseDistanceForMarine( marine, target, db.bot.brain.lastGateId )

                        -- Bias against going to build structures that are already reserved
                        if teamBrain:GetNumOthersAssignedToEntity( marine, "reserve-" .. target:GetId() ) > 1 then
                            dist = dist * 2.0
                        end

                        return dist
                    end
                end)

            return {target = target, distance = dist}

        end)

    s:Add("nearbyBuildable",
        function(db, marine)
            PROFILE("MarineBrain - GetNearbyBuildable")

            local teamNumber = marine:GetTeamNumber()
            local teamBrain = GetTeamBrain(teamNumber)

            local memories = teamBrain:GetMemoriesAtLocation(marine:GetLocationName(), teamNumber)
            local bestWeight = 0.0
            local bestEnt = nil

            for _, mem in ipairs(memories) do
                local ent = Shared.GetEntity(mem.entId)

                -- we exclude power points here if there are no structures requiring them to be built
                local buildIfPowerPoint = not ent:isa("PowerPoint") or ent:HasConsumerRequiringPower()

                if HasMixin(ent, "Construct") and not ent:GetIsBuilt() and buildIfPowerPoint then
                    local numOthers = teamBrain:GetNumOthersAssignedToEntity( marine, mem.entId )

                    local dist = GetBotWalkDistance(marine, ent)

                    -- reduce importance of this structure based on how many players are already building it
                    local weight = 1.0 / math.max(1.0, dist * numOthers)

                    if weight > bestWeight then
                        bestWeight = weight
                        bestEnt = ent
                    end
                end
            end

            return bestEnt

        end)

    s:Add("nearestCyst", function(db, marine)

            local marinePos = marine:GetOrigin()
            table.clear(nearbyCystScratch)
            local cysts = Shared.GetEntitiesWithTagInRange("class:Cyst", marinePos, 25, nil, nearbyCystScratch)

            local dist, cyst
            for i = 1, #cysts do
                local nearbyCyst = cysts[i]
                if nearbyCyst:GetIsSighted() then
                    local cystDist = GetBotWalkDistance(marine, nearbyCyst)
                    if cystDist ~= nil and (dist == nil or cystDist < dist) then
                        dist = cystDist
                        cyst = nearbyCyst
                    end
                end
            end

            return {entity = cyst, distance = dist}
            end)
            
    s:Add("nearestBabbler", function(db, marine)
            local marinePos = marine:GetOrigin()
            table.clear(nearbyBabblerScratch)
            local babblers = Shared.GetEntitiesWithTagInRange("class:Babbler", marinePos, 10, nil, nearbyBabblerScratch)

        --Make sure we "should" be able to see, and it's not attached to a lifeform
            local dist, babbler
            local eyePos, viewDir
            for i = 1, #babblers do
                local nearbyBabbler = babblers[i]
                if not nearbyBabbler:GetIsClinged() then
                    local babblerPos = nearbyBabbler:GetOrigin()
                    local babblerDist = marinePos:GetDistance( babblerPos )
                    if dist == nil or babblerDist < dist then
                        if not eyePos then
                            eyePos = marine:GetEyePos()
                            viewDir = marine:GetViewCoords().zAxis
                        end
                        if IsPointInCone( babblerPos, eyePos, viewDir, db.bot.aim.viewAngle * 0.5 ) or babblerDist < 1.5
                                or (nearbyBabbler.moveType == kBabblerMoveType.Attack and db.bot:GetBotCanSeeTarget(nearbyBabbler)) then
                            dist = babblerDist
                            babbler = nearbyBabbler
                        end
                    end
                end
            end

            return 
            {
                entity = babbler, 
                distance = dist
            }
        end)

    s:Add("attackNearbyCyst",
        function(db, marine)
            local teamBrain = GetTeamBrain(marine:GetTeamNumber())
            
            local memories = teamBrain:GetMemoriesAtLocation(marine:GetLocationName(), marine:GetTeamNumber())

            local shouldAttack = false

            for _, mem in ipairs(memories) do
                local ent = Shared.GetEntity(mem.entId)

                if HasMixin(ent, "Construct") and (not ent:isa("PowerPoint") or ent:GetIsSocketed() and ent.isCorroded) or ent:isa("ARC") then
                    shouldAttack = true
                    break
                end
            end
    
            return shouldAttack
        end)

    s:Add("attackNearestCyst", function(db, marine) --BOT-FIXME This needs to use whatever the maximum possible infestation range is for Cyst (regardless of maturity, etc.)
    
            local cyst = db:Get("nearestCyst")

            if not cyst.entity then
                return false
            end

            local weldable = db:Get("nearbyWeldable")
            if weldable ~= nil then
                local cystPos = cyst.entity:GetOrigin()
                local powerPos = weldable:GetOrigin()
                --DebugLine( cystPos, powerPos, 0.0, 1,1,0,1,  true )
                return cystPos:GetDistance(powerPos) < 15 or cystPos:GetDistance(marine:GetOrigin()) < 5
            else
                return cyst.entity:GetOrigin():GetDistance(marine:GetOrigin()) < 15
            end

        end)
            
    -- Team-scope. The team sense stores false where this returned nil, so it
    -- is translated back here and callers see exactly what they saw before.
    s:Add("comPingElapsed", function(db, marine)
            local elapsed = GetTeamBrain(marine:GetTeamNumber()):GetTeamSense("comPingElapsed")
            if elapsed == false then
                return nil
            end
            return elapsed
            end)

    s:Add("comPingPosition", function(db, marine)
            
            local rawPos = GetGamerules():GetTeam(marine:GetTeamNumber()):GetCommanderPingPosition()
            -- the position is usually up in the air somewhere, so pretend we did a commander pick to put it somewhere sensible
            local trace = GetCommanderPickTarget(
                marine, -- not right, but whatever
                rawPos,
                true, -- worldCoords Specified
                false, -- isBuild
                true -- ignoreEntities
                )

            if trace ~= nil and trace.fraction < 1 then
                return trace.endPoint
            else
                return  nil
            end

            end)

    return s

end