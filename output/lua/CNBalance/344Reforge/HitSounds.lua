-- Built on first use: the main menu loads this file without kTechId.
local areaHitSoundWeapons

local function GetIsAreaHitSoundWeapon( weaponId )
    areaHitSoundWeapons = areaHitSoundWeapons or set { kTechId.Spray, kTechId.BileBomb, kTechId.Shockwave,
        kTechId.Cannon, kTechId.AcidRocket, kTechId.AcidSpray }
    return areaHitSoundWeapons[weaponId]
end

if Client then

    kHitSounds =
    {
        "sound/hitsounds_client.fev/hitsounds/low",  -- low impact
        "sound/hitsounds_client.fev/hitsounds/mid",  -- mid impact
        "sound/hitsounds_client.fev/hitsounds/high", -- high impact
    }

    local kHitSoundPitch = 0.0
    local kHitSoundVol = 0.0

    for _,hitsound in ipairs( kHitSounds ) do
        Client.PrecacheLocalSound( hitsound )
    end

    function HitSounds_GetIsEnabledForWeapon( weaponId )
        return not GetIsAreaHitSoundWeapon(weaponId) or GetAdvancedOption("hitsounds_aoe")
    end

    function HitSounds_PlayHitsound( i )
        if kHitSounds[i] then
            StartSoundEffect( kHitSounds[i], kHitSoundVol, kHitSoundPitch )
        end
    end

    function HitSounds_SyncOptions(volume, pitch)
        kHitSoundVol = Clamp(volume or Client.GetOptionFloat("hitsound-vol", 0.25), 0, 1)
        kHitSoundPitch = Clamp(pitch or Client.GetOptionFloat("hitsound-pitch", 0), -2, 2)
    end

end

if Server then

    local hits = {}

    -- Percentages used for weapons with variable damage
    local kHitSoundHigh = 0.9
    local kHitSoundMid = 0.5

    local kHitSoundHighShotgunHitCount = 14
    local kHitSoundMidShotgunHitCount = 6

    local kHitSoundHighXenoHitCount = 4
    local kHitSoundMidXenoHitCount = 2

    local kHitSoundEnabledForWeapon =
    set {
        kTechId.Axe, kTechId.Welder, kTechId.Pistol, kTechId.Rifle, kTechId.Shotgun, kTechId.Flamethrower, kTechId.GrenadeLauncher, kTechId.HeavyMachineGun,
        kTechId.Claw, kTechId.Minigun, kTechId.Railgun,
        kTechId.Bite, kTechId.Parasite, kTechId.Xenocide,
        kTechId.Spit, kTechId.Spray, kTechId.BileBomb,
        kTechId.LerkBite, kTechId.Spikes,
        kTechId.Swipe, kTechId.Stab,
        kTechId.Gore, kTechId.Shockwave,
    }


    function HitSound_IsEnabledForWeapon( techId )
        return techId and kHitSoundEnabledForWeapon[techId]
    end

    function HitSound_RecordHit( attacker, target, amount, point, overkill, weapon )
        attacker = (attacker and attacker:GetId()) or Entity.invalidId
        target = (target and target:GetId()) or Entity.invalidId

        local hit
        for i=1,#hits do
            hit = hits[i]
            if hit.attacker == attacker and hit.target == target and hit.weapon == weapon then
                if amount > 0 then
                    hit.point = point -- always use the last point that caused damage
                end
                hit.amount = hit.amount + amount
                hit.overkill = hit.overkill + overkill
                hit.hitcount = hit.hitcount + 1
                return
            end
        end

        if amount > 0 then
            hits[#hits+1] =
            {
                attacker = attacker,
                target = target,
                amount = amount,
                point = point,
                overkill = overkill,
                weapon = weapon,
                hitcount = 1
            }
        end

    end

    -- Let mods determine the sound to be played in case they add their own weapons, etc
    function HitSound_ChooseSound(hit)
        local sound = 1
        local attacker = Shared.GetEntity(hit.attacker)
        if hit.weapon == kTechId.Railgun then
            -- Railgun hitsound is based on charge amount
            local chargeAmount = ( ( hit.overkill / NS2Gamerules_GetUpgradedDamageScalar( attacker, hit.weapon ) ) - kRailgunDamage ) / kRailgunChargeDamage
            if kHitSoundHigh <= chargeAmount then
                sound = 3
            elseif kHitSoundMid <= chargeAmount then
                sound = 2
            end
        elseif hit.weapon == kTechId.GrenadeLauncher then
            -- Grenade Launcher is not affected by weapon upgrades
            local damageAmount = hit.overkill / kGrenadeLauncherGrenadeDamage
            if kHitSoundHigh <= damageAmount then
                sound = 3
            elseif kHitSoundMid <= damageAmount then
                sound = 2
            end
        elseif hit.weapon == kTechId.Shotgun then
            -- Shotgun hitsound is based on number of pellets that hit a single target
            if kHitSoundHighShotgunHitCount <= hit.hitcount then
                sound = 3
            elseif kHitSoundMidShotgunHitCount <= hit.hitcount then
                sound = 2
            end
        elseif hit.weapon == kTechId.LerkBite then
            sound = 3
        end

        return sound
    end

    function HitSound_DispatchHits()
        local hitsounds = {}
        local hitweapons = {}
        local attackers = {}
        local xenocounts = {}
        local xenoattacker = {}

        for i = 1, #hits do
            local hit = hits[i]
            local attacker = Shared.GetEntity(hit.attacker)
            local target = Shared.GetEntity(hit.target)

            if attacker and target and target:isa("Player") and not target:isa("Embryo") then

                local sound = HitSound_ChooseSound(hit)

                -- I suppose this doesn't make Xeno hitsounds super moddable, but...
                if hit.weapon == kTechId.Xenocide then
                    -- Xenocide hitsound is based on number of people hit
                    xenocounts[attacker] = ( xenocounts[attacker] or 0 ) + 1
                    if xenocounts[attacker] == 1 then
                        table.insert(xenoattacker, attacker)
                    end
                end

                -- Prefer sending an event only for the best hit. On a tie an area attack gives way:
                -- the client may mute it, and that must not silence the other weapon.
                local chosen = hitsounds[attacker]
                if chosen == nil then
                    table.insert(attackers, attacker)
                    hitsounds[attacker] = sound
                    hitweapons[attacker] = hit.weapon
                elseif sound > chosen or (sound == chosen and GetIsAreaHitSoundWeapon(hitweapons[attacker])) then
                    hitsounds[attacker] = sound
                    hitweapons[attacker] = hit.weapon
                end
            end

            -- Send the accumulated damage message
            if attacker then
                SendDamageMessage( attacker, hit.target, hit.amount, hit.point, hit.overkill )
            end

        end

        -- Xenocide hitsound is based on number of people hit
        for i = 1, #xenoattacker do
            local sound = 1
            local attacker = xenoattacker[i]
            local xenocount = xenocounts[attacker]

            if kHitSoundHighXenoHitCount <= xenocount then
                sound = 3
            elseif kHitSoundMidXenoHitCount <= xenocount then
                sound = 2
            end

            -- Prefer sending an event only for the best hit
            hitsounds[attacker] = math.max( hitsounds[attacker] or 0, sound )
        end

        for i = 1, #attackers do
            local attacker = attackers[i]
            local sound = hitsounds[attacker]

            local msg = BuildHitSoundMessage(sound, hitweapons[attacker])

            -- damage reports must be reliable when not spectating
            Server.SendNetworkMessage(attacker, "HitSound", msg, true)
        end

        -- Clear the record
        hits = {}
    end

    -- Hook the UpdateServer event just in case Player.OnProcessMove wasn't called or was overridden
    Event.Hook("UpdateServer", HitSound_DispatchHits)
end
