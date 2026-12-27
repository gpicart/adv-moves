-- New Bug moves (record format: docs/dev/new-moves.md).
local Anims = require((...):gsub("Bug$", "BugAnims"))
local Moves = {}

Moves.BUG_BITE = {
  name = "BUG BITE", type = "BUG", power = 60, accuracy = 100, pp = 20,
  category = "physical", contact = true,
  description = "Bites, and eats the BERRY the foe holds.",
  standIn = "LEECH_LIFE",
  install = function(_, load) Moves.BUG_BITE.after = load("newmoves.BugBite").after end,
  anim = Anims.bugBite,
}

Moves.X_SCISSOR = {
  name = "X-SCISSOR", type = "BUG", power = 80, accuracy = 100, pp = 15,
  category = "physical", contact = true,
  description = "Slashes the foe with crossed claws.",
  standIn = "FURY_CUTTER",
  install = function(_, load) load("newmoves.Pieces").install() end,
  anim = Anims.xScissor,
}

Moves.BUG_BUZZ = {
  name = "BUG BUZZ", type = "BUG", power = 90, accuracy = 100, pp = 10,
  category = "special", sound = true,
  effect = "SPECIAL_DEFENSE_DOWN_HIT", chance = 10,
  description = "A damaging buzz that may lower SP. DEF.",
  standIn = "SIGNAL_BEAM",
  install = function(_, load) load("newmoves.Buzz").install() end,
  anim = Anims.bugBuzz,
}

Moves.U_TURN = {
  name = "U-TURN", type = "BUG", power = 70, accuracy = 100, pp = 20,
  category = "physical", contact = true,
  description = "Hits, then the user switches out.",
  standIn = "FURY_CUTTER",
  install = function(env, load) load("newmoves.SwitchOut").install(env, load, "U_TURN") end,
  anim = Anims.uTurn,
}

Moves.STRUGGLE_BUG = {
  name = "STRUGGLE BUG", type = "BUG", power = 50, accuracy = 100, pp = 20,
  category = "special", target = "both",
  effect = "SPECIAL_ATTACK_DOWN_HIT", chance = 100,
  description = "Resists the foes. Lowers their SP. ATK.",
  standIn = "SILVER_WIND",
  install = function(_, load)
    load("newmoves.Pieces").install()
    load("newmoves.BugRays").install()
  end,
  anim = Anims.struggleBug,
}

return Moves
