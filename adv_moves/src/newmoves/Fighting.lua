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
  -- A flurry of its own: fists and kicks all over the target, then a big
  -- blow with a white flash.
  anim = function(kit)
    return kit.flurry({
      { x = -16, y = -14, part = "fist" }, { x = 14, y = 6, part = "kick" },
      { x = 12, y = -18, part = "fist" }, { x = -14, y = 12, part = "stomp" },
      { x = 0, y = -4, part = "fist" }, { x = 18, y = -8, part = "kick" },
      { x = -20, y = 0, part = "fist" }, { x = 6, y = 14, part = "stomp" },
      { x = -8, y = -20, part = "fist" }, { x = 16, y = 10, part = "fist" },
      { x = 0, y = 0, part = "fist" },
    }, { flash = kit.rgb(31, 31, 31) })
  end,
}

return Moves
