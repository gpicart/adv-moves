-- What each new Fire move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

function T.FLAME_CHARGE(t)
  t.types(t.them, t.TYPE.NORMAL)
  t.use("FLAME_CHARGE")
  t.check(t.stage(t.me, "speed") == 1, "raises the user's Speed")
  t.me.stages.speed = 6
  t.use("FLAME_CHARGE", { keep = true })
  t.check(t.stage(t.me, "speed") == 6 and not table.concat(t.lines, " "):find("higher"), "says nothing at the top")
  t.use("FLAME_CHARGE", { hp = 1 })
  t.check(t.fainted(t.them) and t.stage(t.me, "speed") == 1, "also on a knock-out")
  t.use("FLAME_CHARGE", { accuracy = 0 })
  t.check(t.stage(t.me, "speed") == 0, "not on a miss")
  local before = t.me.ability
  t.me.ability = "SHEER_FORCE"
  t.use("FLAME_CHARGE")
  t.check(t.stage(t.me, "speed") == 0, "nor with Sheer Force")
  t.me.ability = before
end

function T.FIRE_FANG(t)
  t.types(t.them, t.TYPE.NORMAL)
  t.use("FIRE_FANG", { chance = 100 })
  t.check(t.status(t.them) == "BRN", "burns")
  local flinches = 0
  for _ = 1, 300 do
    t.use("FIRE_FANG", { chance = -1 })
    if t.them.flinched then flinches = flinches + 1 end
  end
  t.check(flinches > 5 and flinches < 80, "makes flinch about 1 time in 10: " .. flinches .. " of 300")
end

function T.FLARE_BLITZ(t)
  t.types(t.them, t.TYPE.NORMAL)
  local dealt = t.use("FLARE_BLITZ", { chance = 100 })
  t.check(t.status(t.them) == "BRN", "burns")
  t.check(dealt > 0 and 999 - t.hp(t.me) == math.floor(dealt / 3), "a third of the damage as recoil")
  t.use("FLARE_BLITZ", { hp = 30 })
  t.check(t.fainted(t.them) and t.hp(t.me) == 989, "recoil of the HP taken on a knock-out")
  t.use("FLARE_BLITZ", { userHp = 1 })
  t.check(t.fainted(t.me), "the recoil can knock the user out")
  t.use("FLARE_BLITZ", { accuracy = 0 })
  t.check(t.hp(t.me) == 999, "no recoil on a miss")
  t.ad:applyStatus(t.me, "FRZ", t.them, { force = true })
  t.ad:applyStatus(t.them, "FRZ", t.me, { force = true })
  t.use("FLARE_BLITZ", { chance = -1, keep = true })
  t.check(t.status(t.me) == nil and t.status(t.them) == nil, "thaws both")
end

function T.LAVA_PLUME(t)
  t.types(t.them, t.TYPE.NORMAL)
  t.use("LAVA_PLUME", { chance = 100 })
  t.check(t.status(t.them) == "BRN", "burns")
end

return T
