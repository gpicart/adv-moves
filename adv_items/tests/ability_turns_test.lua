-- The hidden abilities of Speed, accuracy, weather and the end of the turn
-- (src/abilities/) on stand-in engine modules.  Real battles are the
-- driver's job (tests/drivers/ability_turns.lua, ability_doubles.lua).
package.path = "./?.lua;" .. package.path
local folder = "adv_items.src.abilities."
local Traits = require(folder .. "MoveTraits")
local Speed = require(folder .. "SpeedRules")
local Aim = require(folder .. "AimRules")
local Blocks = require(folder .. "Blocks")
local Absorb = require(folder .. "Absorb")
local TurnEnd = require(folder .. "TurnEnd")
local Patch = require("adv_items.src.shared.Patch")
local t = require("shared.tests.kit").new()
local function same(got, want, msg)
  t.check(got == want, ("%s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

local GROWL, TACKLE, SPORE, TOXIC, REST = 45, 33, 147, 92, 156
local ROWS = {
  [GROWL] = { numId = GROWL, power = 0, accuracy = 100, target = 8, effect = 18 },
  [TACKLE] = { numId = TACKLE, power = 40, accuracy = 95, target = 0, effect = 0, type = 0 },
  [SPORE] = { numId = SPORE, power = 0, accuracy = 100, target = 0, effect = 1 },
  [TOXIC] = { numId = TOXIC, power = 0, accuracy = 85, target = 0, effect = 33 },
  [REST] = { numId = REST, power = 0, accuracy = 0, target = 16, effect = 37 },
}

local function newAdapter(w)
  local ad = { _st = w.st, said = {} }
  ad.roll = function(_, low) return w.dice or low end
  ad.abilityOf = function(_, b) return b.ability end
  ad.status = function(_, b) return b.status end
  ad.clearStatus = function(_, b) b.status = nil end
  ad.hp = function(_, b) return b.hp end
  ad.maxHp = function(_, b) return b.maxHp end
  ad.heal = function(_, b, n) b.hp = math.min(b.maxHp, b.hp + n) end
  ad.applyHpLoss = function(_, b, n) b.hp = b.hp - n end
  ad.isFainted = function(_, b) return b.hp <= 0 end
  ad.hasType = function(_, b, id) return b.type1 == id end
  ad.canApplyStatus = function(_) return true end
  ad.say = function(self, text) self.said[#self.said + 1] = text end
  ad.sayText = function(self, id) self.said[#self.said + 1] = id end
  ad.sayFail = function(self) self.said[#self.said + 1] = "FAIL" end
  return ad
end

local function world()
  local w = { Patch = Patch, st = { battlers = {} }, hook = {} }
  w.Adapter = { new = function() return newAdapter(w) end }
  w.ability = function(b) return b and b.ability end
  w.weather = function() return w.st.weather end
  w.Rules = { weather = { kind = function(kind) return kind end } }
  w.hooks = { wrap = function(_, name, fn) w.hook[name] = fn end }
  w.battlers = function(st) return { st.battlers[0], st.battlers[1] } end
  w.Moves = { get = function(n) return ROWS[n] end, priority = function(n) return n == 98 and 1 or 0 end }
  w.State = { battler = function(st, id) return st.battlers[id] end, PARTNER = function(id) return (id + 2) % 4 end,
    idOf = function(b) return b.id end }
  w.Engine = { resetTargetValues = function() end,
    speedOf = function(b) return b.mon.speed end, forEachTarget = function(M, body) return body(M) end,
    planTurnActions = function(st) return st.battlers[0].mon.speed end, planTurnFromActions = function() end }
  w.Abilities = { id = function(key) return key end, applyStatus = function() return true end,
    absorb = function() return false end, endTurn = function() return "engine" end }
  w.Secondary = { changeStat = function(_, b, stat, n) b.stages[stat] = (b.stages[stat] or 0) + n end,
    persistItem = function(b, item) b.kept = item end }
  w.name = function(_, b) return b.name or "X" end
  w.show = function() end
  w.isBerry, w.itemName = function(n) return n == 142 end, function() return "SITRUS BERRY" end
  w.plainText = function(id) return id end
  w.adapter = function() return w.ad end
  return w
end

local function start(...)
  local w = world()
  for _, module in ipairs({ ... }) do module.install(w) end
  w.ad = w.Adapter.new()
  return w
end

local function testSpeed()
  local w = start(Speed)
  local function speed(ability, more)
    local b = more or {}
    b.ability, b.mon = ability, { speed = 100 }
    local got = w.Engine.speedOf(b, w.st, w.ad)
    same(b.mon.speed, 100, "the stat goes back")
    return got
  end
  same(speed("QUICK_FEET", { status = "SLP" }), 150, "Quick Feet")
  same(speed("QUICK_FEET", { status = "PAR" }), 600, "Quick Feet, before the engine's quarter")
  same(speed("QUICK_FEET", { status = 0 }), 100, "Quick Feet, healthy")
  local b = { item = 142 }
  same(speed("UNBURDEN", b), 100, "Unburden, with its item")
  b.item = 0
  same(speed("UNBURDEN", b), 200, "Unburden, without it")
  same(speed("UNBURDEN"), 100, "Unburden, never had one")
  w.st.weather = "SAND"
  same(speed("SAND_RUSH"), 200, "Sand Rush")
  w.st.battlers = { [0] = { ability = "SAND_RUSH", mon = { speed = 10 } }, [1] = { mon = { speed = 10 } } }
  same(w.Engine.planTurnActions(w.st, w.ad), 20, "in the turn's order too")
end

local function testPrankster()
  local w = start(Speed)
  w.st.battlers = { [0] = { ability = "PRANKSTER", mon = { speed = 50 } }, [1] = { mon = { speed = 100 } } }
  local function first(mine, theirs)
    return w.hook["battle.turn_order"](function() return "engine" end, nil, nil, nil, nil,
      { battle = w.st, firstId = 0, secondId = 1, playerMove = mine, enemyMove = theirs })
  end
  ROWS[98] = ROWS[TACKLE]
  same(first(GROWL, TACKLE), true, "a status move goes first")
  same(first(TACKLE, TACKLE), "engine", "an attack does not")
  same(first(GROWL, 98), false, "against Quick Attack, by Speed")
  w.st.advTrickRoom = 1
  same(first(GROWL, 98), true, "the other way in Trick Room")
  w.st.battlers[1].ability = "PRANKSTER"
  same(first(GROWL, GROWL), "engine", "two of them, as always")
end

local function testAim()
  local w = start(Aim)
  local function chance(ability, more)
    local target, got, over = more or {}, nil, nil
    target.ability = ability
    local M = { adapter = w.ad, user = {}, target = target, move = ROWS[target.move or TACKLE] }
    w.Engine.forEachTarget(M, function(m)
      over = m.accOverride
      got = w.hook["battle.accuracy"](function(c) return c.accuracy end, { accuracy = 100 })
    end)
    return got, over
  end
  same(chance("TANGLED_FEET", { confusionTurns = 2 }), 50, "Tangled Feet")
  same(chance("TANGLED_FEET"), 100, "Tangled Feet, not confused")
  w.st.weather = "HAIL"
  same(chance("SNOW_CLOAK"), 80, "Snow Cloak")
  same(select(2, chance("WONDER_SKIN", { move = TOXIC })), 50, "Wonder Skin, a status move")
  same(select(2, chance("WONDER_SKIN")), nil, "Wonder Skin, an attack")
end

local function testBlocks()
  local w = start(Blocks)
  local function works(number, target, user)
    local done = false
    w.ad.said = {}
    local M = { adapter = w.ad, user = user or {}, target = target, move = ROWS[number], anim = {},
      attackString = function() end, ppReduce = function() end }
    if number == REST then M.target = M.user end
    w.Engine.forEachTarget(M, function() done = true end)
    return done, w.ad.said[1]
  end
  same(select(2, works(SPORE, { ability = "OVERCOAT" })), "STRINGID_PKMNSXBLOCKSY", "Overcoat, a powder")
  same(works(TOXIC, { ability = "OVERCOAT" }), true, "Overcoat, no powder")
  same(works(GROWL, { type1 = 17, side = "foe" }, { ability = "PRANKSTER" }), false, "Prankster, a Dark type")
  same(works(GROWL, { type1 = 17 }, { ability = "PRANKSTER" }), true, "Prankster, a partner of the Dark type")
  same(works(TACKLE, { type1 = 17, side = "foe" }, { ability = "PRANKSTER" }), true, "Prankster, an attack")
  same(works(TOXIC, { ability = "LEAF_GUARD" }), true, "Leaf Guard, no sun")
  w.st.weather = "SUN"
  same(works(TOXIC, { ability = "LEAF_GUARD" }), false, "Leaf Guard, in sun")
  same(works(GROWL, { ability = "LEAF_GUARD" }), true, "Leaf Guard, no status in it")
  same(select(2, works(REST, nil, { ability = "LEAF_GUARD" })), "FAIL", "Leaf Guard cannot Rest")
  same(w.ad:canApplyStatus({ ability = "LEAF_GUARD" }), false, "nor take a status by the way")
  same(w.ad:canApplyStatus({}), true, "anybody else does")
  same(w.Abilities.applyStatus(w.ad, {}, { ability = "LEAF_GUARD" }, "PAR"), false, "nor from an ability")
  local spores = { ability = "EFFECT_SPORE" }
  same(w.Abilities.applyStatus(w.ad, spores, { ability = "OVERCOAT" }, "PAR"), false, "Overcoat, Effect Spore")
  same(w.Abilities.applyStatus(w.ad, {}, { ability = "OVERCOAT" }, "PAR"), true, "Overcoat, another ability")
  same(w.Abilities.applyStatus(w.ad, spores, {}, "PAR"), true, "Effect Spore on anybody else")
end

local function testAbsorb()
  local w = start(Absorb)
  local function drink(hp, moveType, power)
    local target = { ability = "DRY_SKIN", hp = hp, maxHp = 100 }
    local M = { adapter = w.ad, user = {}, target = target, moveType = moveType, anim = {},
      move = { power = power or 40 }, attackString = function() end }
    return w.Abilities.absorb(M), target.hp
  end
  same(select(2, drink(50, 11)), 75, "Dry Skin drinks a quarter")
  same((drink(100, 11)), true, "at full HP it still stops the move")
  same((drink(50, 10)), false, "not Fire")
  same((drink(50, 11, 0)), false, "nor a status move")
  local M = { absorbed = true, absorbChecked = true }
  w.Engine.resetTargetValues(M)
  t.check(M.absorbed == nil and M.absorbChecked == nil, "the next target starts as new")
end

local function testTurnEnd()
  local w = start(TurnEnd)
  local function turn(ability, weather, more)
    local b = more or {}
    b.ability, b.hp, b.maxHp, b.stages, b.id = ability, b.hp or 80, 160, {}, 0
    w.st.weather = weather
    return b, w.Abilities.endTurn(w.ad, b)
  end
  same(turn("SOLAR_POWER", "SUN").hp, 60, "Solar Power")
  same(turn("ICE_BODY", "HAIL").hp, 90, "Ice Body")
  same(turn("DRY_SKIN", "RAIN").hp, 100, "Dry Skin, rain")
  same(turn("DRY_SKIN", "SUN").hp, 60, "Dry Skin, sun")
  same(turn("HYDRATION", "RAIN", { status = "SLP" }).status, nil, "Hydration")
  same(turn("HYDRATION", nil, { status = "SLP" }).status, "SLP", "Hydration, no rain")
  local b = turn("MOODY")
  t.check(b.stages.attack == 2 and b.stages.defense == -1, "Moody")
  same(select(2, turn("BLAZE")), "engine", "any other is the engine's")
  w.dice = 1
  same(turn("HARVEST", nil, { expUsedHeldItem = 142 }).item, nil, "Harvest, half the time")
  same(turn("HARVEST", "SUN", { expUsedHeldItem = 142 }).kept, 142, "Harvest, always in sun")
  same(turn("HARVEST", "SUN", { expUsedHeldItem = 7 }).item, nil, "Harvest, no Berry")
  w.st.double, w.st.battlers[2] = true, { hp = 1, status = "PAR" }
  turn("HEALER")
  same(w.st.battlers[2].status, nil, "Healer")
end

t.check(Traits.powder(ROWS[SPORE]) and not Traits.powder(ROWS[TOXIC]), "powders")
for _, test in ipairs({ testSpeed, testPrankster, testAim, testBlocks, testAbsorb, testTurnEnd }) do test() end
t.finish()
