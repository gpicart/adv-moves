-- What each new Water move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

function T.AQUA_JET(t)
  t.types(t.them, t.TYPE.NORMAL)
  t.check(t.use("AQUA_JET") > 0, "hits")
end

function T.LIQUIDATION(t)
  t.types(t.them, t.TYPE.NORMAL)
  t.use("LIQUIDATION", { chance = 100 })
  t.check(t.stage(t.them, "defense") == -1, "lowers Defense")
end

function T.AQUA_TAIL(t)
  t.types(t.them, t.TYPE.NORMAL)
  t.check(t.use("AQUA_TAIL") > 0, "hits")
  t.check(t.use("AQUA_TAIL", { accuracy = 0 }) == 0, "can miss")
end

function T.WAVE_CRASH(t)
  t.types(t.them, t.TYPE.NORMAL)
  local dealt = t.use("WAVE_CRASH")
  t.check(dealt > 0 and 999 - t.hp(t.me) == math.floor(dealt / 3), "a third of the damage as recoil")
  t.me.ability = 69  -- Rock Head
  t.use("WAVE_CRASH")
  t.check(t.hp(t.me) == 999, "no recoil with Rock Head")
end

function T.SCALD(t)
  t.types(t.them, t.TYPE.NORMAL)
  t.use("SCALD", { chance = 100 })
  t.check(t.status(t.them) == "BRN", "burns")
  t.ad:clearStatus(t.them)
  t.ad:applyStatus(t.them, "FRZ", t.me, { force = true })
  t.check(t.status(t.them) == "FRZ", "the target is frozen")
  t.use("SCALD", { chance = -1, keep = true })
  t.check(t.status(t.them) == nil, "thaws the target")
  t.ad:applyStatus(t.me, "FRZ", t.them, { force = true })
  t.check(t.use("SCALD", { chance = -1, keep = true }) > 0 and t.status(t.me) == nil, "thaws the user")
end

return T
