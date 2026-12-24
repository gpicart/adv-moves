-- New Fairy moves (record format: docs/dev/new-moves.md).
local Moves = {}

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

return Moves
