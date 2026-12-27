-- New Steel moves (record format: docs/dev/new-moves.md).
local Anims = require((...):gsub("Steel$", "SteelAnims"))

local Moves = {}

-- Quick Attack's native effect is a plain hit that the trainers' AI knows
-- goes first.
Moves.BULLET_PUNCH = {
  name = "BULLET PUNCH", type = "STEEL", power = 40, accuracy = 100, pp = 30,
  category = "physical", contact = true, priority = 1,
  effect = "QUICK_ATTACK", flags = { kingsRock = true },
  description = "Punches as fast as bullets. Strikes first.",
  standIn = "MACH_PUNCH",
  anim = Anims.bulletPunch,
}

Moves.IRON_HEAD = {
  name = "IRON HEAD", type = "STEEL", power = 80, accuracy = 100, pp = 15,
  category = "physical", contact = true,
  effect = "FLINCH_HIT", chance = 30,
  description = "A ram with an iron-hard head. May cause flinching.",
  standIn = "IRON_TAIL",
  anim = Anims.ironHead,
}

Moves.MIRROR_SHOT = {
  name = "MIRROR SHOT", type = "STEEL", power = 65, accuracy = 85, pp = 10,
  category = "special",
  effect = "ACCURACY_DOWN_HIT", chance = 30,
  description = "A flash from a polished body. May cut accuracy.",
  standIn = "SWIFT",
  anim = Anims.mirrorShot,
}

Moves.FLASH_CANNON = {
  name = "FLASH CANNON", type = "STEEL", power = 80, accuracy = 100, pp = 10,
  category = "special",
  effect = "SPECIAL_DEFENSE_DOWN_HIT", chance = 10,
  description = "Fires gathered light. May lower SP. DEF.",
  standIn = "SIGNAL_BEAM",
  anim = Anims.flashCannon,
}

-- Power 25 x target's Speed / user's Speed + 1, up to 150.  Quick Claw is
-- left out: the engine writes its turn as an endless Speed.
local function gyroPower(attacker, defender, opts)
  local speedOf = require("src.core.game3.battle.engine").speedOf
  local st = setmetatable({ randomTurnNumber = 0xFFFF }, { __index = opts.st })
  local own = math.max(1, speedOf(attacker, st, opts.adapter))
  return math.min(150, math.floor(25 * speedOf(defender, st, opts.adapter) / own) + 1)
end

-- Power 1 in the record: the summary shows it as "---".
Moves.GYRO_BALL = {
  name = "GYRO BALL", type = "STEEL", power = 1, accuracy = 100, pp = 5,
  category = "physical", contact = true,
  description = "A high-speed spin. Stronger the slower the user.",
  standIn = "METAL_CLAW",
  powerRule = gyroPower,
  install = function(_, load)
    load("newmoves.Pieces").install()
    load("newmoves.GyroRings").install()
  end,
  anim = Anims.gyroBall,
}

return Moves
