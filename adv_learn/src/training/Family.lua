-- Who the people are: their clothes, their words and their prices
-- (docs/dev/training-plan.md).
local Family = {}

Family.BADGES = 3
Family.CHEAP = 100

-- Map name without the game's prefix: the column of the right wall where
-- they stand, one below the other, from the row TOP down.
-- The last one is Johto's, of A Tale Across the Sea.
Family.WALL = { MAUVILLE_CITY_POKEMON_CENTER_1F = 13, CELADON_CITY_POKEMON_CENTER_1F = 14, GOLDENROD_CENTER = 14 }
Family.TOP = 3

-- Their clothes' new colours, from light to dark, and the grandson's hair.
local RED = { { 255, 115, 82 }, { 238, 33, 41 }, { 156, 0, 41 } }
local CYAN = { { 148, 247, 255 }, { 24, 197, 255 }, { 0, 115, 222 }, { 8, 58, 140 } }
local GREEN = { { 189, 255, 115 }, { 66, 222, 82 }, { 0, 148, 74 }, { 0, 99, 66 } }
local BLOND = { { 255, 231, 74 }, { 247, 181, 16 }, { 140, 74, 0 } }

-- `look`, by family of games: a person of the game's own, and what the
-- colours `from` become.  `graphics` is our own picture number, so that
-- nobody else in the game changes colour.  `each`: the price is for each
-- stat changed.
Family.ROWS = {
  {
    id = "ev", graphics = 9051, price = 500,
    look = {
      rse = { graphics = 48, from = { { 206, 99, 74 }, { 148, 58, 41 }, { 82, 16, 0 } }, colours = RED },
      frlg = { graphics = 61, from = { { 206, 173, 99 }, { 123, 115, 66 }, { 58, 58, 25 } }, colours = RED },
    },
    hello = "I'm MR. EV! I move the effort a\nPOKéMON has put into its training."
      .. "\\pIt's {STR_VAR_1}.\nShall we?",
    done = "There! All that effort is now\nwhere you wanted it.",
    egg = "An EGG has made no effort yet!\nCome back when it hatches.",
  },
  {
    id = "iv", graphics = 9052, price = 1000, each = true,
    look = {
      rse = { graphics = 33, from = { { 230, 82, 99 }, { 197, 0, 49 }, { 99, 0, 25 }, { 49, 0, 25 } }, colours = CYAN },
      frlg = { graphics = 41,
        from = { { 239, 115, 66 }, { 173, 66, 58 }, { 165, 140, 239 }, { 107, 82, 189 }, { 66, 58, 99 } },
        colours = { CYAN[2], CYAN[3], BLOND[1], BLOND[2], BLOND[3] } },
    },
    hello = "Hey, I'm MR. IV! I bring out the\ntalent a POKéMON was born with."
      .. "\\pIt's {STR_VAR_1}.\nWant to try?",
    done = "See? It had that talent in it\nall along!",
    egg = "An EGG? Let it hatch first,\nthen we'll see what it's got!",
  },
  {
    id = "nature", graphics = 9053, price = 500,
    look = {
      rse = { graphics = 30,
        from = { { 206, 99, 74 }, { 115, 189, 0 }, { 66, 123, 0 }, { 16, 58, 0 }, { 82, 16, 0 } },
        colours = { GREEN[1], GREEN[1], GREEN[2], GREEN[3], GREEN[4] } },
      frlg = { graphics = 35, from = { { 255, 165, 181 }, { 214, 107, 123 }, { 140, 66, 82 } },
        colours = { GREEN[1], GREEN[2], GREEN[3] } },
    },
    hello = "I'm MRS. NATURE, dear. A cup of my\ntea can change anyone's nature."
      .. "\\pIt's {STR_VAR_1}.\nShall I pour?",
    done = "My, what a change!\nIt seems happier already.",
    egg = "An EGG can't drink tea, dear.\nBring it back when it hatches.",
  },
}

-- With A Tale Across the Sea, once, in the region they were not met in.
Family.BOAT = "Oh, it's you! Surprised?\nWe took the boat too!"

Family.BYE = "I'll be right here.\nCome back any time."
Family.POOR = "Oh, but you don't have\nenough money for that."

Family.STUCK = "Oh, dear. This one is far too\nset in its ways. Keep your money."
-- Spinda's spots go with its nature.
Family.SPOTS = "Its spots will change!"

-- What the old man says when they meet, a box each.
Family.MEETING = {
  "Ah, a TRAINER! Welcome!\nI'm MR. EV, and this is my family.",
  "This is my grandson, MR. IV,\nand my wife, MRS. NATURE.",
  "I move the effort of a POKéMON's\ntraining from one stat to another.",
  "He brings out the talent it was\nborn with, and she, a new nature.",
  "It's not free, but it's worth it!\nWe'll be over there, by the wall.",
}

-- The wall of a map: its column, or nil.
function Family.wallAt(mapId)
  local place = type(mapId) == "string" and mapId:match("^%u%u_(.+)$")
  return Family.WALL[place]
end

return Family
