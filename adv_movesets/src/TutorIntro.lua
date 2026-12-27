-- What the first tutor of the new moves met in a save says before
-- teaching: who they are, and where their four friends are in that region.
local TutorIntro = {}

-- Where each of a region's five is, in the order of Tutors.ROWS.
local LEAGUE = "at the POKéMON LEAGUE"
local TOWNS = {
  kanto = { "LAVENDER", "FUCHSIA", "SAFFRON", "VIRIDIAN", LEAGUE },
  hoenn = { "VERDANTURF", "LILYCOVE", "FORTREE", "SOOTOPOLIS", LEAGUE },
  johto = { "AZALEA", "GOLDENROD", "CIANWOOD", "BLACKTHORN", LEAGUE },
}
-- By the game's prefix in the map's name.
local REGIONS = { FR = "kanto", LG = "kanto", EM = "hoenn", RU = "hoenn", SA = "hoenn", JO = "johto" }

local PAGES = {
  "Oh, a new face! I'm a MOVE TUTOR.\nI teach rare moves, and it's free.",
  "I have four friends who teach too,\nand each one knows other moves.",
  "They're at POKéMON CENTERS as well,\ndressed in purple like me.",
  "One is %s,\none %s,",
  "one %s, and the last one\n%s.",
  "Some of them wait for TRAINERS with\nfive GYM BADGES, others with eight.",
}
-- The last page: talked to at their place, or having come up to the player.
local ENDINGS = {
  asked = "Tell them I said hello!\nNow, which move will it be?",
  visit = "Tell them I said hello! I'll be over\nthere if you want to learn a move.",
}

-- Where the other four are ("in LILYCOVE"), or nil on a map of no region we know.
function TutorIntro.friends(mapId, tutor)
  local towns = TOWNS[REGIONS[mapId:match("^(%u%u)_")]]
  if not towns then return nil end
  local list = {}
  for i, town in ipairs(towns) do
    if i ~= tutor then list[#list + 1] = town == LEAGUE and town or "in " .. town end
  end
  return list
end

-- The whole introduction of a map's tutor, or nil.  `ending`: "asked" or
-- "visit".
function TutorIntro.text(mapId, tutor, ending)
  local friends = TutorIntro.friends(mapId, tutor)
  if not friends then return nil end
  local pages = table.concat(PAGES, "\\p"):format(friends[1], friends[2], friends[3], friends[4])
  return pages .. "\\p" .. ENDINGS[ending]
end

return TutorIntro
