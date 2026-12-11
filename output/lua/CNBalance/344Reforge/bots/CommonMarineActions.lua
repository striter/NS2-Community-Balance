
function FindNearestPhaseGate(marine, favoredGateId, fromPos, fromLocationHint)

    local teamNumber = marine:GetTeamNumber()
    local target = fromPos or marine
    local bestDist, bestGate

    for _, gate in ientitylist(Shared.GetEntitiesWithClassname("PhaseGate")) do

        if HasMixin(gate, "Team") and gate:GetTeamNumber() == teamNumber and
                gate:GetIsBuilt() and gate:GetIsPowered() and gate:GetIsLinked() then

            local dist = GetBotWalkDistance(gate, target, fromLocationHint)
            if gate:GetId() == favoredGateId then
                dist = dist * 0.9
            end

            if bestDist == nil or dist < bestDist then
                bestDist = dist
                bestGate = gate
            end

        end

    end

    return bestDist, bestGate

end

-- "" means "no location": GetBotWalkDistance treats it like nil but does not rescan.
local function GetWalkTargetLocationHint(to)

    local pos
    if to:isa("Vector") then
        pos = to
    elseif to:isa("ScriptActor") then
        return nil
    else
        pos = to:GetOrigin()
    end

    local location = GetLocationForPoint(pos)
    return location and location:GetName() or ""

end

function GetPhaseDistanceWithNearestGate(marine, to, p0Dist, p0)

    local toLocationHint = GetWalkTargetLocationHint(to)
    local p1Dist, p1 = FindNearestPhaseGate(marine, nil, to, toLocationHint)
    local walkDistance = GetBotWalkDistance(marine, to, toLocationHint)

    -- Favor the euclid dist just a bit..to prevent thrashing  ....McG: eh, not convinced this comment is correct
    local hasTwoPhasegates = (p0 and p1) and (p0:GetId() ~= p1:GetId())
    if hasTwoPhasegates and (p0Dist + p1Dist) < walkDistance then
        return (p0Dist + p1Dist), p0
    else
        return walkDistance, nil
    end

end

function GetPhaseDistanceForMarine(marine, to, lastNearestGateId )
    PROFILE("MarineBrain - GetPhaseDistanceForMarine")

    local p0Dist, p0 = FindNearestPhaseGate(marine, lastNearestGateId)
    return GetPhaseDistanceWithNearestGate(marine, to, p0Dist, p0)

end

local inf = tonumber("inf")

local function GetPhaseGateLinkedLocations(marine, locName)
	local rooms = {}
	local hasLocalGate = false
	local teamNumber = marine:GetTeamNumber()

	for _, gate in ientitylist(Shared.GetEntitiesWithClassname("PhaseGate")) do
		if gate:GetTeamNumber() == teamNumber and gate:GetIsBuilt() and gate:GetIsPowered() and gate:GetIsLinked() then
			local gateLoc = gate:GetLocationName()
			if gateLoc == locName then
				hasLocalGate = true
			elseif gateLoc ~= "" then
				rooms[gateLoc] = true
			end
		end
	end

	return hasLocalGate and rooms or {}
end

--Return the closest entity in the given set which is all of:
-- + built
-- + powered
-- + in a 'nearby' room (directly connected to the current, or through a phase gate)
function FilterNearbyMarineEntity(marine, ents, favoredId, lastGateId)
	local bestDist = inf
	local bestEnt = nil

	local locName = marine:GetLocationName()

	local nearby = GetLocationGraph():GetDirectPathsForLocationName(locName)
	-- The graph answers a location it does not know with an empty set rather
	-- than nil, and an empty set is truthy, so test emptiness and not
	-- existence. Without this the loop below would run for an unknown
	-- location and match same-location entities, which is a behaviour change
	-- this branch is not making.
	if not nearby or #nearby == 0 then
		return bestDist, bestEnt
	end

	local gateRooms = GetPhaseGateLinkedLocations(marine, locName)
	local p0Found, p0Dist, p0 = false

	for i = 1, #ents do
		local ent = Shared.GetEntity(ents[i])

		local entLoc = ent:GetLocationName()
		if (locName == entLoc or nearby:Contains(entLoc) or gateRooms[entLoc]) and ent:GetIsBuilt() and ent:GetIsPowered() then
			if not p0Found then
				p0Dist, p0 = FindNearestPhaseGate(marine, lastGateId)
				p0Found = true
			end
			local dist, _ = GetPhaseDistanceWithNearestGate( marine, ent, p0Dist, p0 )

			if ents[i] == favoredId then
				dist = dist * 0.9
			end

			if dist < bestDist then
				bestDist = dist
				bestEnt = ent
			end
		end
	end

	return bestDist, bestEnt
end

--Return the closest entity (potentially across the map) in the given set which is all of:
-- + built
-- + powered
function FilterNearestMarineEntity(marine, ents, favoredId, lastGateId)
	local bestDist = inf
	local bestEnt = nil
	local p0Found, p0Dist, p0 = false

	for i = 1, #ents do
		local ent = Shared.GetEntity(ents[i])

		if ent:GetIsBuilt() and ent:GetIsPowered() then
			if not p0Found then
				p0Dist, p0 = FindNearestPhaseGate(marine, lastGateId)
				p0Found = true
			end
			local dist, _ = GetPhaseDistanceWithNearestGate( marine, ent, p0Dist, p0 )

			if ents[i] == favoredId then
				dist = dist * 0.9
			end

			if dist < bestDist then
				bestDist = dist
				bestEnt = ent
			end
		end
	end

	return bestDist, bestEnt
end
