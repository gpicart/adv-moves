-- What a mod asks about the game being played.
local World = {}

-- The save's flags and the engine's own badge list: a badge's flag is not
-- the same in Hoenn's games as in Kanto's.
local function badgeFlags()
  return require("src.core.game3.scripting.flags"), require("src.core.game3.scripting.space").getStore()
end

-- With A Tale Across the Sea (adv_across_the_sea) Kanto is played inside
-- Emerald, with its own flags and badges: that mod's regions (its
-- src/RegionRows.lua says what a row has), the player's first.  None without
-- it.  `find`: the mod API's mod.find, asked on every call.
function World.regions(find)
  local found = type(find) == "function" and find("adv_across_the_sea")
  local regions = type(found) == "table" and found.exports and found.exports.regions
  return type(regions) == "function" and regions() or {}
end

-- hasBadge(n): whether the player has badge `n` (1 to 8) of the game, or of
-- the region they are in.
function World.badgeAsker(find)
  return function(n)
    local here = World.regions(find)[1]
    if here then return here.hasBadge(n) end
    local Flags, store = badgeFlags()
    return store ~= nil and Flags.hasBadge(store, n) == true
  end
end

-- How many badges the player has, of every region.
function World.badgeCount()
  local Flags, store = badgeFlags()
  return store and Flags.countBadges(store) or 0
end

-- With A Tale Across the Sea, the region a map is of (a row of
-- World.regions); nil without it.
function World.regionOf(find, mapId)
  for _, region in ipairs(World.regions(find)) do
    if region.owns(mapId) then return region end
  end
end

-- The id of the map the player is on, and every map's scripts.
function World.currentMap() return require("src.core.game3.objects")._mapId end
function World.scriptBundle() return require("src.core.game3.scripting.space").bundle end

return World
