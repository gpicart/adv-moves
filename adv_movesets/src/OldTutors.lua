-- The games' own move tutors in the same clothes as the new ones
-- (src/Tutors.lua): whoever teaches a move is known from afar.  They keep
-- their place, their words and their move.
--
-- Not here: who makes a move be remembered or forgotten.
local OldTutors = {}

-- Map name without the game's prefix: where they stand, { x, y } each.
OldTutors.PLACES = {
  -- FireRed and LeafGreen.
  ROUTE_4 = { { 47, 3 }, { 50, 3 } },                              -- MEGA PUNCH, MEGA KICK
  VIRIDIAN_CITY = { { 8, 26 } },                                   -- DREAM EATER
  PEWTER_CITY_MUSEUM_1F = { { 26, 7 } },                           -- SEISMIC TOSS
  ROCK_TUNNEL_B1F = { { 2, 29 } },                                 -- ROCK SLIDE
  CELADON_CITY = { { 26, 19 } },                                   -- SOFTBOILED
  CELADON_CITY_DEPARTMENT_STORE_3F = { { 10, 9 } },                -- COUNTER
  SILPH_CO_2F = { { 10, 4 } },                                     -- THUNDER WAVE
  SAFFRON_CITY_COPYCATS_HOUSE_2F = { { 9, 6 } },                   -- MIMIC
  FUCHSIA_CITY = { { 15, 11 } },                                   -- SUBSTITUTE
  CINNABAR_ISLAND_POKEMON_LAB_RESEARCH_ROOM = { { 5, 4 } },        -- METRONOME
  VICTORY_ROAD_2F = { { 40, 9 } },                                 -- DOUBLE-EDGE
  MT_EMBER_EXTERIOR = { { 29, 45 } },                              -- EXPLOSION
  TWO_ISLAND_CAPE_BRINK_HOUSE = { { 4, 4 } },                      -- the starters' three
  FOUR_ISLAND_HOUSE1 = { { 8, 3 } },                               -- BODY SLAM
  SEVEN_ISLAND = { { 7, 18 } },                                    -- SWORDS DANCE
  -- Emerald.
  SLATEPORT_CITY_POKEMON_FAN_CLUB = { { 11, 8 } },                 -- SWAGGER
  MAUVILLE_CITY = { { 13, 7 } },                                   -- ROLLOUT
  VERDANTURF_TOWN_POKEMON_CENTER_1F = { { 10, 6 } },               -- FURY CUTTER
  LAVARIDGE_TOWN_HOUSE = { { 8, 4 } },                             -- MIMIC
  FALLARBOR_TOWN_MART = { { 7, 2 } },                              -- METRONOME
  FORTREE_CITY_HOUSE2 = { { 6, 3 } },                              -- SLEEP TALK
  LILYCOVE_CITY_DEPARTMENT_STORE_ROOFTOP = { { 15, 5 } },          -- SUBSTITUTE
  MOSSDEEP_CITY = { { 19, 25 } },                                  -- DYNAMICPUNCH
  SOOTOPOLIS_CITY_POKEMON_CENTER_1F = { { 2, 3 } },                -- DOUBLE-EDGE
  PACIFIDLOG_TOWN_POKEMON_CENTER_1F = { { 12, 8 } },               -- EXPLOSION
  BATTLE_FRONTIER_LOUNGE7 = { { 2, 5 }, { 6, 5 } },                -- for BATTLE POINTS
}
-- Whose maps these are; Ruby and Sapphire have no tutors.
OldTutors.GAMES = { EM = true, FR = true, LG = true }

function OldTutors.at(mapId)
  local game, place = tostring(mapId):match("^(%u%u)_(.+)$")
  return OldTutors.GAMES[game] and OldTutors.PLACES[place]
end

local function dressAt(objects, x, y, graphics)
  for _, person in ipairs(objects or {}) do
    if tonumber(person.x) == x and tonumber(person.y) == y then
      person.graphicsId, person.graphics = graphics, graphics
      -- A Tale Across the Sea reads its Kanto's people by that game's
      -- numbers; this one is ours in every game.
      person.region = nil
      return 1
    end
  end
  return 0
end

-- `events`: the script bundle's, by map.  Returns how many tutors are
-- dressed now.
function OldTutors.dress(events, graphics)
  local count = 0
  for mapId, event in pairs(events) do
    for _, at in ipairs(OldTutors.at(mapId) or {}) do
      count = count + dressAt(event.objects, at[1], at[2], graphics)
    end
  end
  return count
end

return OldTutors
