-- Which region a map is of and how many badges its player has there.  Two of
-- the regions of A Tale Across the Sea have a game, and a row in
-- World.regions; Johto has none, and that mod tells of it apart.
local Places = {}

local function drawnRegions(find)
  local sea = type(find) == "function" and find("adv_across_the_sea")
  local list = type(sea) == "table" and sea.exports and sea.exports.drawnRegions
  return list and list() or {}
end

local function drawnRegion(find, mapId)
  for _, region in ipairs(drawnRegions(find)) do
    if region.owns(mapId) then return region end
  end
end

local function regionOf(World, find, mapId)
  return World.regionOf(find, mapId) or drawnRegion(find, mapId)
end

-- "hoenn", "kanto" or "johto"; nil in a game of one region.
function Places.regionId(World, find, mapId)
  local region = regionOf(World, find, mapId)
  return region and region.id
end

function Places.badges(World, find, mapId)
  local region = regionOf(World, find, mapId)
  return region and region.badges() or World.badgeCount()
end

return Places
