-- ======= Copyright (c) 2003-2022, Unknown Worlds Entertainment, Inc. All rights reserved. =======
--
-- lua/bots/AlienCommanderBrain_TechPathData.lua
--
-- Created by: Darrell Gentry (darrell@unkownworlds.com)
--
-- ========= For more information, visit us at http://www.unknownworlds.com =====================

Script.Load("lua/TechTreeConstants.lua")

kAlienTechPathOverrideType = enum(
{
    'None',
    'BileBomb'
})

-- Table of research order of Alien Commander Bot.
-- Each group of things in a "tier" can be randomized to provide variance,
-- but they're already ordered in terms of biomass requirements
local kAlienCommanderTechPath =
{

    -- Tier 1
    {
        kTechId.MetabolizeEnergy,
        kTechId.BileBomb,
    },

    -- Tier 2
    {
        kTechId.Leap,
        kTechId.Spores,
        kTechId.BoneShield,
        kTechId.MetabolizeHealth,
    },

    -- Tier 3
    {
        kTechId.Umbra,
        kTechId.Stab,
        kTechId.Xenocide,
        kTechId.Stomp,
    },

    -- Tier 4
    {
        kTechId.Contamination,
    }

}

local function GetTechPathBiomassLevel(techNode)

    local biomassLevel = 0

    local preTechId = techNode:GetPrereq1()
    if kBioMassTechIdsSet[preTechId] then
        biomassLevel = math.max(biomassLevel, kTechToBiomassLevel[preTechId] or 0)
    end

    preTechId = techNode:GetPrereq2()
    if kBioMassTechIdsSet[preTechId] then
        biomassLevel = math.max(biomassLevel, kTechToBiomassLevel[preTechId] or 0)
    end

    return biomassLevel

end

local kAlienTechPathOverrides =
{
    {
        type = kAlienTechPathOverrideType.BileBomb,

        techPath =
        {
            -- Tier 1
            {
                kTechId.BileBomb,
            }
        },

        condition = function(sdb, com)

            local timePassed = sdb:Get("gameMinutes") >= 5

            local comTeam = com:GetTeamNumber()
            local techTree = GetTechTree(comTeam)
            assert(techTree)

            local techNode = techTree:GetTechNode(kTechId.BileBomb)
            assert(techNode)

            local hasTech = techNode:GetAvailable()
            local inProgress = techNode:GetResearching()

            return timePassed and not hasTech and not inProgress

        end,
    }
}

local function GetTechPath(brain, com)

    local techPathType = kAlienTechPathOverrideType.None
    local techPath = kAlienCommanderTechPath

    -- Check all override techpaths
    for _, techPathOverride in ipairs(kAlienTechPathOverrides) do
        if techPathOverride.condition(brain:GetSenses(), com) then
            techPathType = techPathOverride.type
            techPath = techPathOverride.techPath
            break
        end
    end

    return techPathType, techPath

end

-- Pass in non-Biomass Tech only!
function GetHasTechForTechPathForAliens(brain, com, techId)

    local comTeam = com:GetTeamNumber()
    local techTree = GetTechTree(comTeam)
    assert(techTree)

    local techNode = techTree:GetTechNode(techId)
    assert(techNode)

    local result = kHasTechResult.NotStarted

    if techNode:GetIsResearch() then

        if techNode:GetResearched() then
            result = kHasTechResult.HasTech
        elseif techNode:GetResearching() then
            result = kHasTechResult.InProgressOrUnbuilt
        end

    elseif techNode:GetAvailable() then
        result = kHasTechResult.HasTech
    end

    return result

end

function GetTechPathProgressForAlien(brain, com)
    PROFILE("GetTechPathProgressForAlien")

    local senses = brain:GetSenses()
    local doables = senses:Get("doableTechIds")
    local comTeam = com:GetTeamNumber()
    local techTree = GetTechTree(comTeam)
    if not techTree then return end

    local team = com:GetTeam()

    local techOverrideType, techPath = GetTechPath(brain, com)
    if techOverrideType ~= brain.currentTechpathOverride then
        brain.currentTechpathOverride = techOverrideType
    end

    local resultTier = 0
    local resultTech = kTechId.None
    local eResultTech = kHasTechResult.None

    local maxTier = #GetEntitiesAliveForTeam("Hive", comTeam)
    for iTier, tierTechIds in ipairs(techPath) do
        if iTier > maxTier then
            resultTech = kTechId.Hive
            break
        end

        local lastTierStepNum = #tierTechIds

        resultTier = iTier
        local isUpgradeTierComplete = true
        for i, tierTechId in ipairs(tierTechIds) do

            local eHasTechResult = GetHasTechForTechPathForAliens(brain, com, tierTechId)
            if eHasTechResult == kHasTechResult.HasTech then
                -- Keep going!
            elseif eHasTechResult == kHasTechResult.InProgressOrUnbuilt then -- Skip!
                isUpgradeTierComplete = false

                if i == lastTierStepNum then -- Last step in tier, consider a hive drop
                    resultTech = kTechId.Hive
                    break
                end

            else
                isUpgradeTierComplete = false

                local techNode = techTree:GetTechNode(tierTechId)
                local biomassLevel = techNode and GetTechPathBiomassLevel(techNode) or 0

                if doables[tierTechId] then
                    resultTech = tierTechId
                    eResultTech = eHasTechResult
                    break
                end

                if biomassLevel > 0 then

                    if team and biomassLevel > team:GetMaxBioMassLevel() then
                        resultTech = kTechId.Hive
                    else
                        resultTech = tierTechId
                        eResultTech = eHasTechResult
                    end

                    break

                end

            end

        end

        if not isUpgradeTierComplete then
            break
        end

    end

    return resultTier, resultTech, eResultTech

end
