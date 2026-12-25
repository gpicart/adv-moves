-- What each new Ground move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

function T.BULLDOZE(t)
  t.use("BULLDOZE")
  t.check(t.stage(t.them, "speed") == -1, "always lowers Speed")
  t.types(t.them, t.TYPE.FLYING)
  t.use("BULLDOZE")
  t.check(t.damage == 0 and t.stage(t.them, "speed") == 0, "nothing on a Flying type")
end

function T.EARTH_POWER(t)
  t.use("EARTH_POWER", { chance = 100 })
  t.check(t.stage(t.them, "spDef") == -1, "lowers Sp. Def")
end

return T
