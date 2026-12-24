-- What each new Grass move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

function T.SEED_BOMB(t)
  t.use("SEED_BOMB")
  t.check(t.stage(t.them, "spDef") == 0 and not t.status(t.them), "no added effect")
end

function T.POWER_WHIP(t)
  t.use("POWER_WHIP", { accuracy = 0 })
  t.check(t.damage == 0, "can miss")
end

function T.ENERGY_BALL(t)
  t.use("ENERGY_BALL", { chance = 100 })
  t.check(t.stage(t.them, "spDef") == -1, "lowers Sp. Def")
end

return T
