-- What each new Bug move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}
local ROOT = os.getenv("ADV_MODS_ROOT") or "."

local CHERI, ORAN, LIECHI, LEFTOVERS, STICKY_HOLD = 133, 139, 168, 200, 60

-- The user's HP after Bug Bite against `item`, and what both hold.
local function bite(t, item, userHp, own)
  t.them.item, t.me.item = item, own or 0
  t.use("BUG_BITE", { userHp = userHp })
  return t.hp(t.me)
end

function T.BUG_BITE(t)
  local own = t.me.item
  t.check(bite(t, ORAN, 900) == 910 and t.them.item == 0, "eats an Oran Berry above half its HP: " .. t.hp(t.me))
  t.check(t.me.item == 0 and not t.me.mon.item, "and holds nothing")
  bite(t, LIECHI, nil, LEFTOVERS)
  t.check(t.stage(t.me, "attack") == 1 and t.me.item == LEFTOVERS, "a pinch Berry works, its own item stays")
  bite(t, CHERI)
  t.check(t.them.item == 0, "a Berry of no use is gone too")
  bite(t, LEFTOVERS)
  t.check(t.them.item == LEFTOVERS, "only Berries")
  t.them.ability = STICKY_HOLD
  t.check(bite(t, ORAN, 900) == 900 and t.them.item == ORAN, "not through Sticky Hold")
  t.plain()
  t.them.substituteHP = 200
  t.check(bite(t, ORAN, 900) == 900 and t.them.item == ORAN, "nor through a Substitute")
  t.them.substituteHP = nil
  t.them.item, t.me.item = 0, own
end

function T.X_SCISSOR(t)
  t.use("X_SCISSOR", { accuracy = 0 })
  t.check(t.damage == 0, "a miss does nothing")
end

function T.BUG_BUZZ(t)
  t.use("BUG_BUZZ", { chance = 100 })
  t.check(t.stage(t.them, "spDef") == -1, "lowers Sp. Def")
  t.them.ability = 43  -- Soundproof
  t.use("BUG_BUZZ")
  t.check(t.damage == 0, "Soundproof stops it")
end

function T.U_TURN(t)
  assert(loadfile(ROOT .. "/adv_movesets/tests/newmoves/SwitchOut.lua"))()(t, "U_TURN")
end

function T.STRUGGLE_BUG(t)
  t.use("STRUGGLE_BUG")
  t.check(t.stage(t.them, "spAtk") == -1, "always lowers Sp. Atk")
end

return T
