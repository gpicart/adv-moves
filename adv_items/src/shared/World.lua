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

-- The regions of that mod with no game of their own: Johto.  None without
-- it, and with a version that does not have them.
function World.drawnRegions(find)
  local found = type(find) == "function" and find("adv_across_the_sea")
  local regions = type(found) == "table" and found.exports and found.exports.drawnRegions
  return type(regions) == "function" and regions() or {}
end

-- What that mod says of the badges, Johto's too, which has no row among the
-- regions: has(n) of the region the player is in, count() of all of them.
-- nil without it, and with a version that does not say.
local function seaBadges(find)
  local found = type(find) == "function" and find("adv_across_the_sea")
  return type(found) == "table" and found.exports and found.exports.badges or nil
end

-- hasBadge(n): whether the player has badge `n` (1 to 8) of the game, or of
-- the region they are in.
function World.badgeAsker(find)
  return function(n)
    local sea = seaBadges(find)
    if sea then return sea.has(n) end
    local here = World.regions(find)[1]
    if here then return here.hasBadge(n) end
    local Flags, store = badgeFlags()
    return store ~= nil and Flags.hasBadge(store, n) == true
  end
end

-- How many badges the player has, of every region with a game.
function World.badgeCount()
  local Flags, store = badgeFlags()
  return store and Flags.countBadges(store) or 0
end

-- The same as a function, with Johto's among them.
function World.badgeCounter(find)
  return function()
    local sea = seaBadges(find)
    return sea and sea.count() or World.badgeCount()
  end
end

-- The most badges the player has in one region: with A Tale Across the Sea,
-- 8 of Kanto's and 2 of Johto's are 8, and 4 of each are 4.  Without it, the
-- game's count.  That mod's `drawnRegions` has Johto, with the same badges().
function World.bestRegionCounter(find)
  return function()
    local best = nil
    local function look(regions)
      for _, region in ipairs(regions) do best = math.max(best or 0, region.badges()) end
    end
    look(World.regions(find))
    look(World.drawnRegions(find))
    return best or World.badgeCount()
  end
end

-- Whether a game of one region has seen its credits.
local function gameClear()
  local Flags, store = badgeFlags()
  local ids = Flags.forVersion(require("src.core.game3.profile").active().id).IDS
  return Flags.getFlag(store, nil, ids.FLAG_SYS_GAME_CLEAR) == true
end

local function anyLeague(regions)
  for _, region in ipairs(regions) do
    if region.league and region.league() then return true end
  end
  return false
end

-- Whether the player has won a League: with A Tale Across the Sea that of
-- any region, Johto's too.
function World.championAsker(find)
  return function()
    local regions = World.regions(find)
    if #regions == 0 then return gameClear() end
    return anyLeague(regions) or anyLeague(World.drawnRegions(find))
  end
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
