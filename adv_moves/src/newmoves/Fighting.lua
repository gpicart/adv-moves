-- New Fighting moves (record format: docs/dev/new-moves.md).
local Moves = {}

-- The example of a move with a rule of its own: the user's two defenses
-- fall after the hit, also when it knocks the target out.
Moves.CLOSE_COMBAT = {
  name = "CLOSE COMBAT", type = "FIGHTING", power = 120, accuracy = 100, pp = 5,
  category = "physical", contact = true,
  description = "An all-out attack. It cuts DEFENSE and SP. DEF.",
  standIn = "SUPERPOWER",
  after = function(M, fx)
    fx.stage(M, M.user, "defense", -1)
    fx.stage(M, M.user, "spDef", -1)
  end,
  -- Comet Punch's flurry closed by Cross Chop.
  anim = function(kit) return kit.join(kit.of("COMET_PUNCH"), kit.of("CROSS_CHOP")) end,
}

return Moves
