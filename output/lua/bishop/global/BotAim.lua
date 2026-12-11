Script.Load("lua/bishop/BishopUtility.lua")

Bishop.debug.FileEntry(debug.getinfo(1, "S"))

---@class BotAim
---@field UpdateAim function

-- The accuracy tiers live in lua/bots/BotAim.lua; this file only keeps bishop's load chain intact.

Bishop.debug.FileExit(debug.getinfo(1, "S"))
