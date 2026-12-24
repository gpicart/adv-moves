-- What each new Fighting move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

function T.CLOSE_COMBAT(t)
  local function drops() return t.stage(t.me, "defense") == -1 and t.stage(t.me, "spDef") == -1 end
  t.use("CLOSE_COMBAT")
  t.check(drops() and t.stage(t.me, "attack") == 0, "lowers the user's Defense and Sp. Def")
  t.use("CLOSE_COMBAT", { hp = 1 })
  t.check(t.fainted(t.them) and drops(), "also on a knock-out")
  t.use("CLOSE_COMBAT", { accuracy = 0 })
  t.check(t.damage == 0 and t.stage(t.me, "defense") == 0, "not on a miss")
end

return T
