-- What each new Dragon move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

function T.DUAL_CHOP(t)
  t.use("DUAL_CHOP")
  t.check(table.concat(t.lines, " "):find("2", 1, true) ~= nil, "hits twice")
end

-- The damage of a hit that is not critical.
local function plainHit(t, id)
  for _ = 1, 50 do
    local damage = t.use(id)
    if not table.concat(t.lines, " "):lower():find("critical", 1, true) then return damage end
  end
end

function T.DRAGON_PULSE(t)
  t.types(t.them, t.TYPE.STEEL)
  local steel = plainHit(t, "DRAGON_PULSE")
  t.types(t.them, t.TYPE.DRAGON)
  t.check(plainHit(t, "DRAGON_PULSE") > steel * 2, "strong on Dragon, weak on Steel")
end

function T.DRACO_METEOR(t)
  t.use("DRACO_METEOR")
  t.check(t.stage(t.me, "spAtk") == -2, "lowers the user's Sp. Atk by two")
  t.use("DRACO_METEOR", { hp = 1 })
  t.check(t.fainted(t.them) and t.stage(t.me, "spAtk") == -2, "also on a knock-out")
  t.use("DRACO_METEOR", { accuracy = 0 })
  t.check(t.damage == 0 and t.stage(t.me, "spAtk") == 0, "not on a miss")
end

return T
