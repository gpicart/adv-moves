-- The four balls of the later games (src/Balls.lua, BallRules, BallPictures,
-- BallArt) on stand-in engine modules.  Real battles are the driver's job
-- (tests/drivers/balls.lua).
package.path = "./?.lua;" .. package.path
local Balls = require("adv_items.src.Balls")
local Rules = require("adv_items.src.BallRules")
local Pictures = require("adv_items.src.BallPictures")
local Art = require("adv_items.src.BallArt")
local Patch = require("adv_items.src.shared.Patch")

local failures, checks = 0, 0
local function same(got, want, msg)
  checks = checks + 1
  if got == want then return end
  failures = failures + 1
  print(("FAIL %s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

local QUICK, DUSK, HEAL, DREAM, POKE = 741, 742, 743, 744, 4

local function testRecords()
  local items, balls = {}, {}
  local refused = Balls.register({
    items = { register = function(_, id, rec) items[id] = rec return rec end },
    balls = { register = function(_, id, rec)
      if id == "DREAM_BALL" then return nil, "taken" end
      balls[id] = rec
      return rec
    end },
  })
  same(table.concat(refused), "DREAM_BALL (taken)", "a refused one is reported")
  for _, ball in ipairs(Balls.ROWS) do
    local rec = items[ball.id]
    same(rec.pocket .. rec.index, "POKE_BALLS" .. ball.number, ball.id .. "'s record")
    same(#rec.name <= 12, true, ball.id .. "'s name fits")
    for line in rec.description:gmatch("[^\n]+") do same(#line <= 21, true, "fits: " .. line) end
  end
  same(balls.QUICK_BALL.multiplier, 10, "a Poke Ball's on its own")
  same(Balls.BY_NUMBER[743], "HEAL_BALL", "a number's id")
end

-- Whole pictures: every letter has its colour.
local function testArt()
  for kind, size in pairs({ bag = { 24, 24 }, thrown = { 16, 48 } }) do
    for _, ball in ipairs(Balls.ROWS) do
      local art, whole = Art[kind][ball.id], true
      same(#art.rows, size[2], ball.id .. " " .. kind .. ": rows")
      for _, row in ipairs(art.rows) do
        whole = whole and #row == size[1]
        for letter in row:gmatch("%a") do whole = whole and art.colors[letter] ~= nil end
      end
      same(whole, true, ball.id .. " " .. kind .. " is whole")
    end
  end
end

local function world()
  local w = { night = false, map = 1, stored = nil }
  w.Catching = {
    ballMultiplier = function() return 20 end,
    tryCatch = function(item, foe, state)
      if w.breaks then error("broken") end
      return w.Catching.ballMultiplier(item, foe, state), nil, 3
    end,
    storeCaught = function(_, foe) w.stored = foe return "res" end,
  }
  Rules.install({ Catching = w.Catching, Patch = Patch, PLAIN = Balls.PLAIN,
    ballOf = function(item) return Balls.BY_NUMBER[item] end,
    mapType = function() return w.map end, isNight = function() return w.night end,
    heal = function(mon) mon.hp, mon.status = mon.maxHp, nil end })
  return w
end

local function testQuick()
  local w = world()
  local menu, throw = w.Catching.ballMultiplier, w.Catching.tryCatch
  same(menu(QUICK, {}, { turn = 0 }), 50, "the first menu")
  same(throw(QUICK, {}, { turn = 1 }), 50, "and its throw")
  same(menu(QUICK, {}, { turn = 1 }), 10, "the second menu")
  same(throw(QUICK, {}, { turn = 2 }), 10, "and its throw")
  same(select("#", throw(QUICK, {}, { turn = 1 })), 3, "the engine's answers all come back")
  w.breaks = true
  same(pcall(throw, QUICK, {}, { turn = 1 }), false, "an engine error still comes out")
  same(menu(QUICK, {}, { turn = 1 }), 10, "and leaves no throw behind")
  same(menu(POKE, {}, { turn = 0 }), 20, "the game's own balls are the engine's")
end

local function testDusk()
  local w = world()
  local function dusk() return w.Catching.ballMultiplier(DUSK, {}, { turn = 0 }) end
  same(dusk(), 10, "by day, outdoors")
  w.map = 4
  same(dusk(), 30, "a cave by day")
  w.map, w.night = 3, true
  same(dusk(), 30, "at night, outdoors")
  w.map = 8
  same(dusk(), 10, "a lit building at night")
  w.map, w.night = nil, nil
  same(dusk(), 10, "no map, no clock")
  for hour, night in pairs({ [0] = true, [3] = true, [4] = false, [19] = false, [20] = true, [23] = true }) do
    same(Rules.isNight(hour), night, hour .. ":00")
  end
end

local function testDream()
  local w = world()
  local function dream(foe) return w.Catching.ballMultiplier(DREAM, foe, { turn = 3 }) end
  same(dream({ status = "SLP" }), 40, "asleep")
  same(dream({ mon = { status = "slp" } }), 40, "asleep, as the Pokemon says it")
  same(dream({ status = "FRZ" }), 10, "frozen")
  same(dream({ mon = {} }), 10, "awake")
  same(dream(nil), 10, "nobody")
end

local function testHeal()
  local w = world()
  local mon = { hp = 1, maxHp = 50, status = "PSN" }
  local foe = { species = 10, mon = mon }
  same(w.Catching.ballMultiplier(HEAL, foe, {}), 10, "a Heal Ball catches as a Poke Ball")
  same(w.Catching.storeCaught({}, foe, HEAL), "res", "the engine's answer comes back")
  same(w.stored.mon.hp .. tostring(w.stored.mon.status) .. w.stored.species, "50nil10", "healed")
  same(mon.hp .. mon.status, "1PSN", "the one in the battle is as it was")
  w.Catching.storeCaught({}, foe, DUSK)
  same(w.stored, foe, "the others heal nobody")
end

local function stubLove()
  local pixels = 0
  return { image = { newImageData = function() return { setPixel = function() pixels = pixels + 1 end } end },
    graphics = { newImage = function() return { setFilter = function() end } end,
      newQuad = function(_, y) return y end } }, function() return pixels end
end

local function testPictures()
  local love = stubLove()
  local light = {}
  local Ui = { ballQuad = function(id) return "engine", id end }
  local Open = { ballIdForItem = function(item) return item end }
  function Open.start(_, _, _, item)
    if item == 0 then error("broken") end
    light[#light + 1] = Open.ballIdForItem(item)
    return light[#light]
  end
  Open.startParticles = Open.start
  Pictures.install({ BattleUi = Ui, BallOpen = Open, Patch = Patch, love = function() return love end,
    rows = Balls.ROWS, art = Art.thrown })
  same(Open.ballIdForItem(DREAM), 103, "a picture of ours")
  same(Open.ballIdForItem(POKE), POKE, "the engine's own")
  same(select(2, Ui.ballQuad(100, 2)), 32, "the third frame")
  same(select(2, Ui.ballQuad(100, 9)), 32, "never past it")
  same(Ui.ballQuad(100, 0), (Ui.ballQuad(100, 1)), "built once")
  same(Ui.ballQuad(12, 0), "engine", "another mod's number is not ours")
  same(Open.start(1, 0, 0, QUICK), 10, "opens with the light of one of the engine's")
  same(pcall(Open.start, 1, 0, 0, 0), false, "an engine error still comes out")
  same(Open.ballIdForItem(QUICK), 100, "and its picture is back")
end

testRecords()
testArt()
testQuick()
testDusk()
testDream()
testHeal()
testPictures()
print(("balls_test: %d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
