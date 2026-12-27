-- Air Balloon (src/HeldAir.lua), Weakness Policy and the orbs
-- (src/HeldAnswers.lua) on stand-in engine modules.  Real battles are the
-- driver's job (tests/drivers/item_answers.lua).
package.path = "./?.lua;" .. package.path
local HeldAir = require("adv_items.src.HeldAir")
local HeldAnswers = require("adv_items.src.HeldAnswers")
local Patch = require("adv_items.src.shared.Patch")

local failures, checks = 0, 0
local function same(got, want, msg)
  checks = checks + 1
  if got == want then return end
  failures = failures + 1
  print(("FAIL %s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

local GROUND, FLYING, FIRE, OHKO = 4, 2, 10, 38

local function newAdapter(w)
  return { hasType = function(_, b, t) return b.type == t end, abilityOf = function(_, b) return b.ability end,
    isFainted = function(_, b) return b.hp == 0 end, hp = function(_, b) return b.hp end,
    activeBattlers = function() return w.active end, say = function(_, text) w.said[#w.said + 1] = text end,
    sayText = function(_, id) w.said[#w.said + 1] = id end, playAnim = function() end, statusAnim = function() end,
    applyStatus = function(_, b, status, source)
      if b.status or b.immune then return false end
      b.status, b.source = status, source
      return true
    end }
end

local function airWorld()
  local w = { said = {}, active = {} }
  w.Types = { ID = { GROUND = GROUND, FLYING = FLYING }, AI_EFFECTIVENESS = { x0 = 0 },
    typeCalc = function() return 10, { immune = w.immune or false }, 1 end, aiTypeCalcUnits = function() return 40 end }
  w.Damage = { calc = function(_, _, t) return 50, { moveType = t, effectiveness = 1, status = w.status } end }
  local function units(vm) vm.units = w.Types.aiTypeCalcUnits(vm.moveType) end
  w.AiCmds = { CMD = { if_type_effectiveness = units, get_highest_type_effectiveness = units } }
  w.Adapter = { new = function() return newAdapter(w) end }
  w.Abilities = { escapeBlocker = function(ad, b) return ad:abilityOf(b) ~= "LEVITATE" and "trapped" or nil end }
  w.Effects = { run = function(_, ad, user) return ad:abilityOf(user) end }
  w.Engine = { switchInEffects = function() return false end, battleStartEffects = function() return false end,
    -- As the engine's one-hit moves: the matchup, then Levitate.
    resolveMove = function(_, target)
      local _, flags = w.Types.typeCalc()
      return (flags.immune or w.ad:abilityOf(target) == "LEVITATE") and "no effect" or "hit", w.ad:abilityOf(target)
    end }
  local env = { Patch = Patch, OHKO = OHKO, held = function(b) return b.item end, name = function() return "X" end,
    move = function(id) return { effect = OHKO, type = id == "fissure" and GROUND or 0 } end }
  for k, v in pairs(w) do env[k] = v end
  HeldAir.install(env)
  w.ad = w.Adapter.new()
  return w
end

local function testFloating()
  local w = airWorld()
  local up, down = { item = "AIR_BALLOON", ability = "STURDY", hp = 5 }, { ability = "STURDY", hp = 5 }
  local damage, info = w.Damage.calc({}, up, GROUND)
  same(damage + info.effectiveness, 0, "Ground does nothing")
  same(info.typeFlags.immune, true, "and says it does not affect it")
  same((w.Damage.calc({}, up, FIRE)), 50, "other types do")
  same((w.Damage.calc({}, down, GROUND)), 50, "as Ground without it")
  same(w.ad:hasType(up, FLYING), true, "no Spikes")
  same(w.ad:hasType(up, FIRE), false, "no other type is made up")
  same(w.ad:abilityOf(up), "STURDY", "its own ability goes on")
  same(w.Abilities.escapeBlocker(w.ad, up), nil, "no Arena Trap")
  same(w.Abilities.escapeBlocker(w.ad, down), "trapped", "Arena Trap without it")
  same(w.Effects.run("EXP_TELEPORT_EFFECT", w.ad, up), "LEVITATE", "Teleport floats")
  same(w.Effects.run("OTHER", w.ad, up), "STURDY", "no other effect does")
  up.expIngrain = true
  same((w.Damage.calc({}, up, GROUND)), 50, "Ingrain holds it down")
end

local function testFissure()
  local w = airWorld()
  local up = { item = "AIR_BALLOON", ability = "PRESSURE" }
  local what, after = w.Engine.resolveMove({}, up, "fissure")
  same(what, "no effect", "Fissure")
  same(after, "PRESSURE", "only the one question is answered so")
  same((w.Engine.resolveMove({}, up, "horn")), "hit", "Horn Drill")
  same((w.Engine.resolveMove({}, { ability = "PRESSURE" }, "fissure")), "hit", "Fissure without it")
  w.immune = true
  w.Engine.resolveMove({}, up, "fissure")
  same(w.ad:abilityOf(up), "PRESSURE", "nothing is left over after the move")
end

local function testAi()
  local w = airWorld()
  local vm = { target = { item = "AIR_BALLOON" }, moveType = GROUND }
  w.AiCmds.CMD.if_type_effectiveness(vm)
  same(vm.units, 0, "the AI knows")
  vm.moveType = FIRE
  w.AiCmds.CMD.get_highest_type_effectiveness(vm)
  same(vm.units, 40, "about Ground only")
  same(w.Types.aiTypeCalcUnits(GROUND), 40, "nothing outside a script")
end

local function testAnnounce()
  local w = airWorld()
  local up = { item = "AIR_BALLOON", hp = 5 }
  same(w.Engine.switchInEffects({}, w.ad, up, {}), true, "said on coming in")
  w.Engine.switchInEffects({}, w.ad, { item = "AIR_BALLOON", hp = 0 }, {})
  w.active = { up, { hp = 5 } }
  w.ad.activeBattlers = function() return w.active end
  w.Engine.battleStartEffects({}, w.ad)
  same(#w.said, 2, "and as the battle starts, by who holds one and stands")
end

local endOfTurn

local function answersWorld()
  local w = { said = {}, used = {} }
  w.Hit = { dealDamage = function(M, damage) return M.sub and 0 or damage end }
  w.Abilities = { onDamage = function() return false end }
  w.Secondary = { STATUS_MSG = { BRN = "burned", TOX = "poisoned" }, set = function(M) M.target.item = 0 end,
    changeStat = function(_, b, stat, delta) b.stages[stat] = math.min(6, (b.stages[stat] or 0) + delta) end }
  w.Residuals = { register = function(_, fn) endOfTurn = fn end }
  local env = { Patch = Patch, held = function(b) return b.item end, name = function() return "X" end,
    use = function(_, b, gone) w.used[#w.used + 1] = gone and "gone" or b.item; b.item = 0 end }
  for k, v in pairs(w) do env[k] = v end
  HeldAnswers.install(env)
  w.ad = newAdapter(w)
  return w
end

-- One attack with this matchup on the holder of `item`.
local function attack(w, item, info, extra)
  local M = { adapter = w.ad, user = {}, target = { item = item, hp = 5, stages = {} }, targetDamaged = true }
  for k, v in pairs(extra or {}) do M[k] = v end
  w.Hit.dealDamage(M, 10, info)
  w.Abilities.onDamage(M)
  return M.target, M
end

local function testPolicy()
  local w = answersWorld()
  local b = attack(w, "WEAK_POLICY", { effectiveness = 2 })
  same(b.stages.attack + b.stages.spAtk, 4, "two stages in each")
  same(b.item, 0, "and used")
  same(attack(w, "WEAK_POLICY", { effectiveness = 1 }).stages.attack, nil, "a neutral hit")
  same(attack(w, "WEAK_POLICY", { effectiveness = 2, fixed = true }).stages.attack, nil, "Seismic Toss")
  same(attack(w, "WEAK_POLICY", { effectiveness = 2, setDamage = true }).stages.attack, nil, "Counter")
  local behind = { targetDamaged = false, hitSubstitute = {} }
  same(attack(w, "WEAK_POLICY", { effectiveness = 2 }, behind).stages.attack, nil, "a Substitute")
  local fainted = { target = { item = "WEAK_POLICY", hp = 0, stages = {} } }
  same(attack(w, "WEAK_POLICY", { effectiveness = 2 }, fainted).stages.attack, nil, "a holder that fainted")
  local full = { item = "WEAK_POLICY", hp = 5, stages = { attack = 6, spAtk = 6 } }
  same(attack(w, nil, { effectiveness = 2 }, { target = full }).item, "WEAK_POLICY", "kept with both full")
  local _, M = attack(w, "WEAK_POLICY", { effectiveness = 2 })
  M.target = { item = "WEAK_POLICY", hp = 5, stages = {} }
  w.Hit.dealDamage(M, 10, { effectiveness = 1 })
  w.Abilities.onDamage(M)
  same(M.target.stages.attack, nil, "the next target of the same move is judged by its own hit")
end

local function testPops()
  local w = answersWorld()
  same(attack(w, "AIR_BALLOON", { effectiveness = 1 }).item, 0, "the balloon pops")
  same(w.used[1], "gone", "for good")
  same(attack(w, "AIR_BALLOON", { effectiveness = 1 }, { targetDamaged = false }).item, "AIR_BALLOON", "not unhurt")
  local M = { adapter = w.ad, user = {}, targetDamaged = true,
    target = { item = "WEAK_POLICY", hp = 5, stages = {} } }
  w.Hit.dealDamage(M, 10, { effectiveness = 2 })
  w.Secondary.set(M, "KNOCK_OFF")
  same(M.target.stages.attack, 2, "answers before Knock Off takes the item")
end

local function testOrbs()
  local w = answersWorld()
  local function turn(item, extra)
    local b = { item = item, hp = 5 }
    for k, v in pairs(extra or {}) do b[k] = v end
    endOfTurn({ adapter = w.ad, target = b })
    return b.status, b
  end
  local status, b = turn("FLAME_ORB")
  same(status, "BRN", "Flame Orb")
  same(b.source, b, "from the holder itself")
  same(w.said[#w.said], "burned", "says so")
  same((turn("TOXIC_ORB")), "TOX", "Toxic Orb")
  same((turn("TOXIC_ORB", { immune = true })), nil, "an immune holder")
  same((turn("TOXIC_ORB", { hp = 0 })), nil, "a fainted one")
  same((turn("LEFTOVERS")), nil, "no other item")
end

testFloating()
testFissure()
testAi()
testAnnounce()
testPolicy()
testPops()
testOrbs()
print(("%d checks, %d failures"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)
