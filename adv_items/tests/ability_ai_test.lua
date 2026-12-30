-- What the trainer AI learns of the later abilities
-- (src/abilities/AiEyes.lua) on stand-in engine modules.  Real battles are
-- the driver's job (tests/drivers/ability_ai.lua).
package.path = "./?.lua;" .. package.path
local AiEyes = require("adv_items.src.abilities.AiEyes")
local Patch = require("adv_items.src.shared.Patch")
local t = require("shared.tests.kit").new()
local function same(got, want, msg)
  t.check(got == want, ("%s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

local WATER, GRASS = 11, 12
local MOVES = {
  [45] = { numId = 45, power = 0, type = 0, effect = 18, flags = 4, target = 8 },      -- Growl
  [39] = { numId = 39, power = 0, type = 0, effect = 19, flags = 4, target = 8 },      -- Tail Whip
  [57] = { numId = 57, power = 95, type = WATER, effect = 0, target = 8 },             -- Surf
  [73] = { numId = 73, power = 0, type = GRASS, effect = 84, flags = 4, target = 0 },  -- Leech Seed
  [75] = { numId = 75, power = 55, type = GRASS, effect = 43, target = 8 },            -- Razor Leaf
  [79] = { numId = 79, power = 0, type = GRASS, effect = 1, flags = 4, target = 0 },   -- Sleep Powder
  [235] = { numId = 235, power = 0, type = GRASS, effect = 132, target = 16 },         -- Synthesis
  [240] = { numId = 240, power = 0, type = WATER, effect = 136, target = 16 },         -- Rain Dance
}

local function world()
  local w = { st = {}, Patch = Patch }
  w.AiVm = { run = function(vm) vm.scores[vm.movesetIndex] = vm.scores[vm.movesetIndex] - 1 end }
  w.Damage = { calc = function() return 50, "info" end }
  w.Moves = { get = function(id) return MOVES[id] end }
  w.Rules = { weather = { effective = function(st) return st.weather end } }
  w.adapter = function() return nil end
  w.ability = function(battler) return battler.ability end
  AiEyes.install(w)
  return w
end

-- The score of a move after a script of the AI's: 99 if ours has no say.
local function score(w, target, move, script, start)
  local vm = { st = w.st, pack = { table = { "BAD", "GOOD" } }, user = { side = "enemy", mon = { moves = { move } } },
    target = target, movesetIndex = 1, scores = { start or 100 } }
  w.AiVm.run(vm, script or "BAD")
  return vm.scores[1]
end

local function testWasted()
  local function wasted(ability, move, sunny) return AiEyes.wasted(ability, MOVES[move], MOVES[move].type, sunny) end
  for _, case in ipairs({
    { "SAP_SIPPER", 75, true }, { "SAP_SIPPER", 73, true }, { "SAP_SIPPER", 57, false }, { "SAP_SIPPER", 235, false },
    { "STORM_DRAIN", 57, true }, { "STORM_DRAIN", 240, false }, { "DRY_SKIN", 57, true }, { "DRY_SKIN", 240, false },
    { "OVERCOAT", 79, true }, { "OVERCOAT", 75, false }, { "MAGIC_BOUNCE", 73, true }, { "MAGIC_BOUNCE", 57, false },
    { "CONTRARY", 45, true }, { "CONTRARY", 79, false }, { "DEFIANT", 39, true }, { "BIG_PECKS", 39, true },
    { "BIG_PECKS", 45, false }, { "LEAF_GUARD", 79, false }, { "SHEER_FORCE", 45, false },
  }) do
    same(wasted(case[1], case[2]), case[3], case[1] .. " and move " .. case[2])
  end
  same(wasted("LEAF_GUARD", 79, true), true, "Leaf Guard in sunshine")
end

local function testScripts()
  local w = world()
  local foe = { side = "player", ability = "SAP_SIPPER", mon = {} }
  same(score(w, foe, 75), 99, "nobody knows yet")
  AiEyes.show({ _st = w.st }, foe, "SAP_SIPPER")
  same(score(w, foe, 75), 89, "once seen, Razor Leaf is useless")
  same(score(w, foe, 57), 99, "Surf is not")
  same(score(w, foe, 75, "GOOD"), 99, "counted once, with the first script")
  same(score(w, foe, 75, "BAD", 4), 0, "never below nothing")
  same(score(w, { side = "player", ability = "SAP_SIPPER", mon = {} }, 75), 99, "another Pokemon with it: not seen")
  foe.ability = "BIG_PECKS"
  same(score(w, foe, 75), 99, "it has another ability now")
  foe.ability, foe.side = "SAP_SIPPER", "enemy"
  same(score(w, foe, 75), 99, "its own partner")
end

local function testDamage()
  local w = world()
  local foe, ad = { ability = "DRY_SKIN", mon = {} }, { _st = nil }
  ad._st = w.st
  same(w.Damage.calc({}, foe, 57, { adapter = ad }), 50, "not seen")
  AiEyes.show(ad, foe, "DRY_SKIN")
  same(w.Damage.calc({}, foe, 57, { adapter = ad }), 0, "seen: no damage")
  same(select(2, w.Damage.calc({}, foe, 57, { adapter = ad })), "info", "and what else it answers")
  same(w.Damage.calc({}, foe, 75, { adapter = ad }), 50, "of another type")
  same(w.Damage.calc({}, foe, 57), 50, "nobody says what battle it is")
end

testWasted()
testScripts()
testDamage()
t.finish()
