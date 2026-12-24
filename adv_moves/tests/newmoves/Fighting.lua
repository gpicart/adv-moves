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

function T.DRAIN_PUNCH(t)
  t.use("DRAIN_PUNCH", { userHp = 400 })
  t.check(t.hp(t.me) == 400 + math.floor(t.damage / 2), "gives back half the damage")
  t.use("DRAIN_PUNCH", { userHp = 400, accuracy = 0 })
  t.check(t.damage == 0 and t.hp(t.me) == 400, "nothing on a miss")
end

function T.VACUUM_WAVE(t)
  t.use("VACUUM_WAVE")
  local even = t.damage
  t.me.mon.spAtk = 900  -- far enough that a critical hit cannot hide it
  t.use("VACUUM_WAVE", { keep = true })
  t.check(t.damage > even * 1.5, "special: Sp. Atk counts")
end

function T.AURA_SPHERE(t)
  t.use("AURA_SPHERE")
  t.me.stages.accuracy, t.them.stages.evasion = -6, 6
  local landed = 0
  for _ = 1, 8 do
    if t.use("AURA_SPHERE", { keep = true, roll = true }) > 0 then landed = landed + 1 end
  end
  t.check(landed == 8, "never misses, " .. landed .. " of 8")
end

function T.FOCUS_BLAST(t)
  t.use("FOCUS_BLAST", { chance = 100 })
  t.check(t.damage > 0 and t.stage(t.them, "spDef") == -1, "may lower Sp. Def")
  t.use("FOCUS_BLAST", { chance = 0 })
  t.check(t.stage(t.them, "spDef") == 0, "not always")
end

return T
