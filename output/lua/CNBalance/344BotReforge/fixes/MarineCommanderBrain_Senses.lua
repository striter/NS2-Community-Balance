-- CNBalance splits the lab into three tech ids that a single PrototypeLab entity converts through in place, and
-- the base senses only carry the exo one. TechPath looks the jetpack branch up by name, and BrainSenses:Get
-- asserts on a name that was never Add'ed, so the sense has to exist for that lookup to return nil instead of
-- throwing. Mirrors the mainExoPrototypeLab shape of the base file.
local baseCreateMarineComSenses = CreateMarineComSenses

function CreateMarineComSenses()

    local s = baseCreateMarineComSenses()

    s:Add("mainJetpackPrototypeLab", function(db)
        local startingLocationId = Shared.GetStringIndex(db.bot.brain:GetStartingTechPoint() or "")
        local units = GetEntitiesAliveForTeamByLocationWithTechId( "PrototypeLab", db.bot:GetTeamNumber(), startingLocationId, kTechId.JetpackPrototypeLab )
        if #units > 0 then
            return units[1]
        end
    end)

    s:Add("mainExoPrototypeLab", function(db)
        local startingLocationId = Shared.GetStringIndex(db.bot.brain:GetStartingTechPoint() or "")
        local units = GetEntitiesAliveForTeamByLocationWithTechId( "PrototypeLab", db.bot:GetTeamNumber(), startingLocationId, kTechId.ExosuitPrototypeLab )
        if #units > 0 then
            return units[1]
        end
    end)

    return s

end
