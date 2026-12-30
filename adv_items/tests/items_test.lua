-- The modern held items (src/Items.lua, HeldEffects.lua, ItemData.lua) on
-- stand-in engine modules.  Real battles are the driver's job
-- (tests/drivers/items.lua).
package.path = "./?.lua;" .. package.path
local Items = require("adv_items.src.Items")
local HeldEffects = require("adv_items.src.HeldEffects")
local ItemData = require("adv_items.src.ItemData")
local Patch = require("adv_items.src.shared.Patch")

local failures, checks = 0, 0
local function check(ok, msg)
  checks = checks + 1
  if not ok then failures = failures + 1; print("FAIL " .. msg) end
end
local function same(got, want, msg) check(got == want, ("%s: %s, expected %s"):format(msg, got, want)) end

local function testRecords()
  local seen, count = {}, 0
  local refused = Items.register({ items = { register = function(_, id, rec)
    count = count + 1
    check(not seen[rec.index], id .. " has a number of its own")
    seen[rec.index] = true
    check(#rec.name <= 14, id .. "'s name fits")
    for line in rec.description:gmatch("[^\n]+") do check(#line <= 20, id .. "'s line fits: " .. line) end
    if id == "EVIOLITE" then return nil, "taken" end
    return rec
  end } })
  same(Items.BY_NUMBER[740], "ROSELI_BERRY", "the last Berry")
  same(count, 41, "records")
  same(table.concat(refused), "EVIOLITE (taken)", "a refused one is reported")
  same(Items.BY_NUMBER[703], "LIFE_ORB", "a number's id")
end

-- Every item has a whole picture, and every picture an item.
local function testPictures()
  local art, count = require("adv_items.src.IconArt"), 0
  for _, row in ipairs(Items.ROWS) do
    local picture, whole = art[row[1]], true
    check(picture ~= nil, row[1] .. " has a picture")
    for y = 1, picture and 24 or 0 do
      local line = picture.rows[y] or ""
      whole = whole and #line == 24
      for letter in line:gmatch("%a") do whole = whole and picture.colors[letter] ~= nil end
    end
    check(whole, row[1] .. "'s picture is whole")
  end
  for _ in pairs(art) do count = count + 1 end
  same(count, #Items.ROWS, "pictures")
end

-- An engine whose base damage is 102 (100 before the last +2).
local function world()
  local w = { info = { effectiveness = 1 }, seen = {} }
  w.Damage = { base = function() return 102 end, calc = function() return 100, w.info end }
  w.Engine = {
    speedOf = function(b) return b.mon.speed end,
    planTurnActions = function(st) w.seen = { st[1].mon.speed, st[2].mon.speed }; return "plan" end,
    planTurnFromActions = function(st) return w.Engine.planTurnActions(st) end,
    forEachTarget = function(M, body) for _, t in ipairs(M.foes) do M.target = t; body(M) end end,
  }
  HeldEffects.install({ Damage = w.Damage, Engine = w.Engine, Patch = Patch,
    held = function(b) return b.item end,
    isPhysical = function(t) return t < 9 end,
    sheers = function(M) return M.sheers end,
    canEvolve = function(species) return species == 1 end,
    battlers = function(st) return st end })
  return w
end

local function testPower()
  local w = world()
  local function hit(a, d, moveType, species)
    return w.Damage.base({ item = a }, { item = d, species = species or 1 }, { type = moveType })
  end
  same(hit(nil, nil, 0), 102, "no item")
  same(hit("MUSCLE_BAND", nil, 0), 112, "Muscle Band, physical")
  same(hit("MUSCLE_BAND", nil, 10), 102, "Muscle Band, special")
  same(hit("WISE_GLASSES", nil, 10), 112, "Wise Glasses, special")
  same(hit("CHOICE_SPECS", nil, 10), 152, "Choice Specs, special")
  same(hit("CHOICE_SPECS", nil, 0), 102, "Choice Specs, physical")
  same(hit("LIFE_ORB", nil, 0), 132, "Life Orb")
  same(hit("FAIRYFEATHER", nil, 18), 122, "Fairy Feather, Fairy move")
  same(hit("FAIRYFEATHER", nil, 10), 102, "Fairy Feather, another type")
  same(hit(nil, "ASSAULT_VEST", 10), 68, "Assault Vest, special")
  same(hit(nil, "ASSAULT_VEST", 0), 102, "Assault Vest, physical")
  same(hit(nil, "EVIOLITE", 0), 68, "Eviolite, can evolve")
  same(hit(nil, "EVIOLITE", 0, 2), 102, "Eviolite, fully evolved")
  local self = { item = "LIFE_ORB", species = 1 }
  same(w.Damage.base(self, self, { type = 0 }), 102, "confusion is not raised")
end

local function testExpertBelt()
  local w = world()
  same((w.Damage.calc({ item = "EXPERT_BELT" })), 100, "Expert Belt, neutral")
  w.info = { effectiveness = 2 }
  same((w.Damage.calc({ item = "EXPERT_BELT" })), 120, "Expert Belt, super effective")
  same((w.Damage.calc({})), 100, "no belt")
  w.info = { effectiveness = 2, fixed = true }
  same((w.Damage.calc({ item = "EXPERT_BELT" })), 100, "Expert Belt, fixed damage")
end

local function testScarf()
  local w = world()
  local a, b = { item = "CHOICE_SCARF", mon = { speed = 101 } }, { mon = { speed = 120 } }
  same(w.Engine.planTurnFromActions({ a, b }), "plan", "the plan comes back")
  same(w.seen[1], 151, "raised once while the turn is planned")
  same(w.seen[2], 120, "the other keeps its own")
  same(a.mon.speed, 101, "and put back")
  same(w.Engine.speedOf(a), 151, "speedOf")
  w.Engine.planTurnActions = nil
  check(not pcall(w.Engine.planTurnFromActions, { a, b }), "an engine error still comes out")
  same(a.mon.speed, 101, "put back after an error")
  same(w.Engine.speedOf(a), 151, "and counted again after it")
  a.expTransform = { speed = 60 }
  w.Engine.speedOf(a)
  same(a.expTransform.speed, 60, "a transformed holder's Speed is put back")
end

local function testLifeOrb()
  local w = world()
  local hp, said, fainted = 95, 0, 0
  local ad = { hp = function() return hp end, maxHp = function() return 95 end, abilityOf = function() end,
    applyHpLoss = function(_, _, n) hp = hp - n end, sayText = function() said = said + 1 end }
  local user = { item = "LIFE_ORB" }
  local function use(landed, holder)
    local M = { adapter = ad, user = holder or user, foes = { {}, {} },
      tryFaintUser = function() fainted = fainted + 1 end }
    w.Engine.forEachTarget(M, function(m) m.hitsLanded = landed end)
  end
  use(1)
  same(hp, 86, "a tenth, once for two targets")
  check(said == 1 and fainted == 1, "says so, and checks the holder")
  use(nil)
  same(hp, 86, "nothing on a miss or a status move")
  use(1, {})
  same(hp, 86, "nothing without the orb")
  hp = 0
  use(1)
  same(hp, 0, "nothing once fainted")
end

local function testItemData()
  local on, hook = true, nil
  ItemData.install({ wrap = function(_, name, fn) same(name, "held_item.trigger", "hook"); hook = fn end },
    function() return on end)
  local function ask(item, effect, parameter)
    return select(2, hook(function() return effect, parameter end, { item = item, mon = { maxHp = 201 } }))
  end
  same(ask("CHARCOAL", "HELD_FIRE_BOOST", 10), 20, "a type item")
  same(ask("SEA_INCENSE", "HELD_WATER_BOOST", 5), 20, "Sea Incense")
  same(ask("SITRUS_BERRY", "HELD_BERRY", 30), 50, "Sitrus Berry")
  same(ask("ORAN_BERRY", "HELD_BERRY", 10), 10, "Oran Berry")
  same(ask("LEFTOVERS", "HELD_LEFTOVERS", 10), 10, "Leftovers")
  same(ask(nil, nil, 0), 0, "no item")
  on = false
  same(ask("CHARCOAL", "HELD_FIRE_BOOST", 10), 10, "ORIGINAL")
end

testRecords()
testPictures()
testPower()
testExpertBelt()
testScarf()
testLifeOrb()
testItemData()
print(("%d checks, %d failures"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)
