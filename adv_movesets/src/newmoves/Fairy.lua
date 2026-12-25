-- New Fairy moves (record format: docs/dev/new-moves.md).
local Anims = require((...):gsub("Fairy$", "FairyAnims"))

local Moves = {}

Moves.PIXIE_SLAP = {
  name = "PIXIE SLAP", type = "FAIRY", power = 40, accuracy = 100, pp = 30,
  category = "physical", contact = true,
  description = "A sparkling slap full of fairy power.",
  standIn = "POUND",
  anim = Anims.pixieSlap,
}

Moves.SPIRIT_BREAK = {
  name = "SPIRIT BREAK", type = "FAIRY", power = 75, accuracy = 100, pp = 15,
  category = "physical", contact = true,
  effect = "SPECIAL_ATTACK_DOWN_HIT", chance = 100,
  description = "Breaks the foe's spirit. Lowers SP. ATK.",
  standIn = "MEGA_PUNCH",
  anim = Anims.spiritBreak,
}

-- The example of a move that only needs a native effect: Aurora Beam's
-- (Attack down), at the chance of the later games.
Moves.PLAY_ROUGH = {
  name = "PLAY ROUGH", type = "FAIRY", power = 90, accuracy = 90, pp = 10,
  category = "physical", contact = true,
  effect = "ATTACK_DOWN_HIT", chance = 10,
  description = "Plays rough with the foe. May lower ATTACK.",
  standIn = "TAKE_DOWN",
  -- Double Slap and Slam's blow in pink, with Charm's hearts.
  anim = function(kit)
    local pink = kit.rgb(31, 12, 22)
    return kit.join(
      kit.of("CHARM"),
      kit.paint(kit.of("DOUBLESLAP"), { HANDS_AND_FEET = pink, IMPACT = pink }),
      kit.flash(pink, { on = "target" }),
      kit.paint(kit.of("SLAM"), { SLAM_HIT = pink, IMPACT = pink }))
  end,
}

Moves.DISARMING_VOICE = {
  name = "DISARM VOICE", type = "FAIRY", power = 40, accuracy = 0, pp = 15,
  category = "special", sound = true, target = "both",
  effect = "ALWAYS_HIT", flags = { kingsRock = true },
  description = "A charming cry that never misses.",
  standIn = "SWIFT",
  anim = Anims.disarmingVoice,
}

-- Three quarters of the damage come back, not Giga Drain's half.
Moves.DRAINING_KISS = {
  name = "DRAININGKISS", type = "FAIRY", power = 50, accuracy = 100, pp = 10,
  category = "special", contact = true,
  description = "A kiss that steals most of the damage as HP.",
  standIn = "MEGA_DRAIN",
  after = function(M, fx) fx.drain(M, 3, 4) end,
  anim = Anims.drainingKiss,
}

Moves.DAZZLING_GLEAM = {
  name = "DAZZLINGLEAM", type = "FAIRY", power = 80, accuracy = 100, pp = 10,
  category = "special", target = "both",
  description = "Damages foes with a powerful flash of light.",
  standIn = "HYPER_VOICE",
  anim = Anims.dazzlingGleam,
}

Moves.MOONBLAST = {
  name = "MOONBLAST", type = "FAIRY", power = 95, accuracy = 100, pp = 15,
  category = "special",
  effect = "SPECIAL_ATTACK_DOWN_HIT", chance = 30,
  description = "Hurls the moon's power. May lower SP. ATK.",
  standIn = "TRI_ATTACK",
  anim = Anims.moonblast,
}

return Moves
