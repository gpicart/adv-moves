-- Who the people are: their clothes, their words and their prices
-- (docs/dev/training-plan.md).
local Family = {}

Family.BADGES = 3
Family.CHEAP = 100

-- Map name without the game's prefix: the column of the right wall where
-- they stand, one below the other, from the row TOP down.
Family.WALL = { MAUVILLE_CITY_POKEMON_CENTER_1F = 13, CELADON_CITY_POKEMON_CENTER_1F = 14 }
Family.TOP = 3

local RED = { { 255, 115, 82 }, { 238, 33, 41 }, { 156, 0, 41 } }

-- `look`, by family of games: a person of the game's own, and what the
-- colours `from` become.  `graphics` is our own picture number, so that
-- nobody else in the game changes colour.
Family.ROWS = {
  {
    id = "ev", graphics = 9051, price = 500,
    look = {
      rse = { graphics = 48, from = { { 206, 99, 74 }, { 148, 58, 41 }, { 82, 16, 0 } }, colours = RED },
      frlg = { graphics = 61, from = { { 206, 173, 99 }, { 123, 115, 66 }, { 58, 58, 25 } }, colours = RED },
    },
    hello = "I'm MR. EV! I move the effort a\nPOKéMON has put into its training."
      .. "\\pIt's {STR_VAR_1} for each POKéMON.\nShall we?",
    done = "There! All that effort is now\nwhere you wanted it.",
    egg = "An EGG has made no effort yet!\nCome back when it hatches.",
  },
}

Family.BYE = "I'll be right here.\nCome back any time."
Family.POOR = "Oh, but you don't have\nenough money for that."

-- What the old man says when they meet, a box each.
Family.MEETING = {
  "Ah, a TRAINER! Welcome!\nI'm MR. EV.",
  "Every battle leaves a POKéMON\nstronger in something: that is effort.",
  "For a few coins I can move it from\none stat to another, as you like.",
  "I'll be over there, by the wall.\nBring me your POKéMON!",
}

-- The wall of a map: its column, or nil.
function Family.wallAt(mapId)
  local place = type(mapId) == "string" and mapId:match("^%u%u_(.+)$")
  return Family.WALL[place]
end

return Family
