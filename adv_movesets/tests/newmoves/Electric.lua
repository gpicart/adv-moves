-- What each new Electric move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}
local ROOT = os.getenv("ADV_MODS_ROOT") or "."

function T.THUNDER_FANG(t)
  t.use("THUNDER_FANG", { chance = 100 })
  t.check(t.status(t.them) == "PAR", "paralyzes")
  local flinches = 0
  for _ = 1, 200 do
    t.use("THUNDER_FANG", { chance = 0 })
    if t.them.flinched then flinches = flinches + 1 end
  end
  t.check(flinches > 3 and flinches < 50, "and by itself, flinching about 10%: " .. flinches .. " of 200")
end

function T.WILD_CHARGE(t)
  t.use("WILD_CHARGE")
  local lost = 999 - t.hp(t.me)
  t.check(t.damage > 0 and lost == math.floor(t.damage / 4), "a quarter of the damage in recoil: " .. lost)
end

function T.DISCHARGE(t)
  t.use("DISCHARGE", { chance = 100 })
  t.check(t.status(t.them) == "PAR", "paralyzes")
end

function T.VOLT_SWITCH(t)
  assert(loadfile(ROOT .. "/adv_movesets/tests/newmoves/SwitchOut.lua"))()(t, "VOLT_SWITCH")
  t.types(t.them, t.TYPE.GROUND)
  t.use("VOLT_SWITCH")
  t.check(t.damage == 0, "nothing against a Ground type")
end

return T
