-- BotAim:UpdateAim indexes kBotTurnSpeeds by the bot's own class name with no fallback and
-- BotMotion:GetRotateSpeed then multiplies the result, so a class missing from the table throws on that bot's
-- first combat frame instead of just turning at normal speed. The base table covers the marine classes and
-- Skulk/Gorge/Lerk/Fade only. Default is the value the unlisted classes would get if the lookup fell back.
BotAim.kBotTurnSpeeds["Onos"] = BotAim.kBotTurnSpeeds["Default"]
BotAim.kBotTurnSpeeds["Prowler"] = BotAim.kBotTurnSpeeds["Default"]
BotAim.kBotTurnSpeeds["Drifter"] = BotAim.kBotTurnSpeeds["Default"]
BotAim.kBotTurnSpeeds["DevouredPlayer"] = BotAim.kBotTurnSpeeds["Default"]
