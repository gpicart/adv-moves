-- What each new Ice move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

function T.ICE_SHARD(t)
  t.types(t.them, t.TYPE.NORMAL)
  t.check(t.use("ICE_SHARD") > 0, "hits")
end

function T.ICE_FANG(t)
  t.types(t.them, t.TYPE.NORMAL)
  t.use("ICE_FANG", { chance = 100 })
  t.check(t.status(t.them) == "FRZ", "freezes")
  local flinches = 0
  for _ = 1, 300 do
    t.use("ICE_FANG", { chance = -1 })
    if t.them.flinched then flinches = flinches + 1 end
  end
  t.check(flinches > 5 and flinches < 80, "makes flinch about 1 time in 10: " .. flinches .. " of 300")
end

function T.ICICLE_CRASH(t)
  t.types(t.them, t.TYPE.NORMAL)
  t.use("ICICLE_CRASH", { chance = 100 })
  t.check(t.them.flinched, "makes the target flinch")
end

function T.TRIPLE_AXEL(t)
  t.types(t.them, t.TYPE.NORMAL)
  local Damage, powers = require("src.core.game3.battle.damage"), {}
  local base = Damage.base
  Damage.base = function(attacker, defender, move, opts)
    powers[#powers + 1] = opts.power
    return base(attacker, defender, move, opts)
  end
  local ok, err = pcall(t.use, "TRIPLE_AXEL")
  Damage.base = base
  t.check(ok and table.concat(powers, " ") == "20 40 60",
    "three kicks of 20, 40 and 60: " .. table.concat(powers, " ") .. " " .. tostring(not ok and err or ""))
end

return T
