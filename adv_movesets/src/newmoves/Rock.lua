-- New Rock moves (record format: docs/dev/new-moves.md).
local Anims = require((...):gsub("Rock$", "RockAnims"))

local Moves = {}

Moves.STONE_EDGE = {
  name = "STONE EDGE", type = "ROCK", power = 100, accuracy = 80, pp = 5,
  category = "physical",
  effect = "HIGH_CRITICAL", flags = { kingsRock = true },
  description = "Stabs with sharp stones. High critical-hit ratio.",
  standIn = "ROCK_SLIDE",
  install = function(_, load)
    load("newmoves.Pieces").install()
    load("newmoves.StoneSpikes").install()
  end,
  anim = Anims.stoneEdge,
}

Moves.POWER_GEM = {
  name = "POWER GEM", type = "ROCK", power = 80, accuracy = 100, pp = 20,
  category = "special",
  description = "Attacks with rays of light from shining gems.",
  standIn = "ANCIENTPOWER",
  install = function(_, load)
    load("newmoves.Pieces").install()
    load("newmoves.GemLight").install()
  end,
  anim = Anims.powerGem,
}

return Moves
