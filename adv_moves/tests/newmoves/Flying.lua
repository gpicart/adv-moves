-- What each new Flying move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

function T.BRAVE_BIRD(t)
  t.use("BRAVE_BIRD")
  local lost = 999 - t.hp(t.me)
  t.check(t.damage > 0 and lost == math.floor(t.damage / 3), "a third of the damage in recoil: " .. lost)
end

function T.AIR_SLASH(t)
  t.use("AIR_SLASH", { chance = 100 })
  t.check(t.them.flinched, "makes the target flinch")
end

-- The weather's own rules, with the roll left to the engine: `odds` is
-- the accuracy it asks for.
function T.HURRICANE(t)
  t.use("HURRICANE", { chance = 100 })
  t.check((t.them.confusionTurns or 0) > 0, "confuses")
  local own, rng = t.st.rng, t.ad:rng()
  local function hitsOn(weather, number)
    t.st.weather, t.st.weatherTurns = weather, weather and 5 or 0
    t.st.rng = function(low, high) return high == 100 and number or rng(low, high) end
    t.use("HURRICANE", { roll = true })
    t.st.rng = own
    t.st.weather, t.st.weatherTurns = nil, 0
    return t.damage > 0
  end
  t.check(hitsOn(nil, 70) and not hitsOn(nil, 71), "70% in clear weather")
  t.check(hitsOn("RAIN", 100), "never misses in the rain")
  t.check(hitsOn("SUN", 50) and not hitsOn("SUN", 51), "50% in the sun")
end

function T.ROOST(t)
  local Residuals = require("src.core.game3.battle.residuals")
  t.types(t.me, t.TYPE.NORMAL, t.TYPE.FLYING)
  t.use("ROOST", { userHp = 100 })
  t.check(t.hp(t.me) == 100 + 499, "restores half its HP: " .. t.hp(t.me))
  t.check(not t.ad:hasType(t.me, t.TYPE.FLYING) and t.me.type1 == t.TYPE.NORMAL, "on the ground: no Flying type")
  Residuals.collectEvents(t.ad)
  t.check(t.me.type1 == t.TYPE.NORMAL and t.me.type2 == t.TYPE.FLYING, "Flying again at the end of the turn")
  t.me.type1, t.me.type2 = t.TYPE.FLYING, nil
  t.use("ROOST", { userHp = 100 })
  t.check(t.me.type1 == t.TYPE.NORMAL and t.me.type2 == nil, "a pure Flying one is Normal")
  Residuals.collectEvents(t.ad)
  t.check(t.me.type1 == t.TYPE.FLYING, "and Flying again")
  t.use("ROOST")
  t.check(t.me.type1 == t.TYPE.FLYING and not t.me.advRoost, "at full HP it fails and stays in the air")
end

function T.ACROBATICS(t)
  local Moves = require("src.core.game3.battle.moves")
  local Damage = require("src.core.game3.battle.damage")
  local function damage(item)
    t.me.item = item
    local row = Moves.get(Moves.numForName("ACROBATICS"))
    return (Damage.calc(t.me, t.them, row, { forceCrit = false, forceRoll = 100, adapter = t.ad, st = t.st,
      rng = function(low) return low end }))
  end
  local item = t.me.item
  local free, holding = damage(0), damage(200)
  t.me.item = item
  t.check(math.abs(free - 2 * holding) <= 4, ("twice as strong with no item: %d, %d"):format(free, holding))
end

return T
