-- What a mod asks about the game being played.
local World = {}

-- The save's flags and the engine's own badge list: a badge's flag is not
-- the same in Hoenn's games as in Kanto's.
local function badgeFlags()
  return require("src.core.game3.scripting.flags"), require("src.core.game3.scripting.space").getStore()
end

-- Whether the player has the game's badge `n` (1 to 8).
function World.hasBadge(n)
  local Flags, store = badgeFlags()
  return store ~= nil and Flags.hasBadge(store, n) == true
end

-- How many of the game's eight badges the player has.
function World.badgeCount()
  local Flags, store = badgeFlags()
  return store and Flags.countBadges(store) or 0
end

-- The id of the map the player is on, and every map's scripts.
function World.currentMap() return require("src.core.game3.objects")._mapId end
function World.scriptBundle() return require("src.core.game3.scripting.space").bundle end

return World
