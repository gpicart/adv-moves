-- The weather rocks, Light Clay, Big Root, Wide Lens, Power Herb
-- (src/HeldQuiet.lua) on stand-in engine modules.  Real battles are the
-- driver's job (tests/drivers/item_quiet.lua).
package.path = "./?.lua;" .. package.path
local HeldQuiet = require("adv_items.src.HeldQuiet")
local Patch = require("adv_items.src.shared.Patch")

local failures, checks = 0, 0
local function same(got, want, msg)
  checks = checks + 1
  if got == want then return end
  failures = failures + 1
  print(("FAIL %s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

local function world()
  local w = { hooks = {}, used = {}, said = {}, Capabilities = { weatherDefaultTurns = 5, screenDefaultTurns = 5 } }
  w.Effects = { run = function()
    if w.breaks then error("broken") end
    return w.Capabilities.weatherDefaultTurns, w.Capabilities.screenDefaultTurns
  end }
  w.Engine = { resolveMove = function(_, act) return act() end }
  w.EffectCtx = { current = function() return w.step end }
  w.State = { heal = function(_, amount) return amount end,
    occupant = function(st, b) return st and st[b] or b end }
  w.Hit = { run = function(M) M.healed = w.State.heal(M.healing or M.user, 100) end }
  w.Secondary = { changeStat = function(_, b, stat, n) b.stages[stat] = (b.stages[stat] or 0) + n end }
  w.ad = { playAnim = function() end,
    say = function(_, text) w.said[#w.said + 1] = text end }
  local env = { Patch = Patch, held = function(b) return b and b.item end, name = function() return "X" end,
    adapter = function() return w.ad end,
    use = function(_, b) w.used[#w.used + 1] = b.item; b.item = nil end }
  for k, v in pairs(w) do env[k] = env[k] or v end
  HeldQuiet.install(env, { wrap = function(_, name, fn) w.hooks[name] = fn end })
  return w
end

local function testLengths()
  local w = world()
  local function lasts(item, id)
    local weather, screen = w.Effects.run(id, nil, { item = item })
    return weather .. " " .. screen
  end
  same(lasts("HEAT_ROCK", "EXP_WEATHER_SUNNY"), "8 5", "Heat Rock, Sunny Day")
  same(lasts("DAMP_ROCK", "EXP_WEATHER_RAINY"), "8 5", "Damp Rock, Rain Dance")
  same(lasts("SMOOTH_ROCK", "EXP_WEATHER_SANDSTORM"), "8 5", "Smooth Rock, Sandstorm")
  same(lasts("ICY_ROCK", "EXP_WEATHER_HAIL"), "8 5", "Icy Rock, Hail")
  same(lasts("HEAT_ROCK", "EXP_WEATHER_RAINY"), "5 5", "Heat Rock, another weather")
  same(lasts("LIGHT_CLAY", "EXP_REFLECT_EFFECT"), "5 8", "Light Clay, Reflect")
  same(lasts("LIGHT_CLAY", "EXP_LIGHT_SCREEN_EFFECT"), "5 8", "Light Clay, Light Screen")
  same(lasts(nil, "EXP_REFLECT_EFFECT"), "5 5", "no item")
  w.breaks = true
  same(pcall(lasts, "HEAT_ROCK", "EXP_WEATHER_SUNNY"), false, "an engine error still comes out")
  same(w.Capabilities.weatherDefaultTurns, 5, "and the length is back")
end

local function testBigRoot()
  local w = world()
  local me, foe = { item = "BIG_ROOT" }, {}
  local function drain(M) w.Hit.run(M); return M.healed end
  same(drain({ user = me }), 130, "a draining move")
  same(drain({ user = foe }), 100, "without it")
  same(drain({ user = foe, healing = me }), 100, "a move that heals the holder is not its own")
  same(w.State.heal(me, 100), 100, "nor is any other heal")
  w.step = { opts = { phase = "leech_seed" } }
  same(w.State.heal(me, 100), 130, "Leech Seed")
  w.step = { opts = { phase = "ingrain" } }
  same(w.State.heal(me, 7), 9, "Ingrain, rounded down")
  w.step = { opts = { phase = "wish" } }
  same(w.State.heal(me, 100), 100, "not Wish")
end

local function testWideLens()
  local w = world()
  local function accuracy(item, n)
    return w.Engine.resolveMove({ item = item }, function()
      return w.hooks["battle.accuracy"](function(c) return c.accuracy end, { accuracy = n })
    end)
  end
  same(accuracy("WIDE_LENS", 85), 93, "Wide Lens")
  same(accuracy(nil, 85), 85, "without it")
  local seen = w.Engine.resolveMove(2, function()
    return w.hooks["battle.accuracy"](function(c) return c.accuracy end, { accuracy = 85 })
  end, 33, 1, {}, { [2] = { item = "WIDE_LENS" } })
  same(seen, 93, "in a double battle, where the engine gives the user's number")
end

local function testPowerHerb()
  local w = world()
  local function strike(item, move)
    local user = { item = item, stages = {} }
    local M = { adapter = w.ad, user = user, attackString = function() w.said[#w.said + 1] = "used" end }
    M.charge = w.Engine.resolveMove(user, function()
      return w.hooks["battle.charge_required"](function(c) return c.charge end, { move = { id = move }, charge = true })
    end)
    if not M.charge then w.Hit.run(M) end
    return M
  end
  same(strike(nil, "SOLAR_BEAM").charge, true, "without it the move charges")
  local M = strike("POWER_HERB", "SOLAR_BEAM")
  same(M.charge, false, "with it, it does not")
  same(table.concat(w.used), "POWER_HERB", "and it is used up")
  same(table.concat(w.said, "/"), "used/X became fully\ncharged by its POWER HERB!", "said after the move")
  same(M.extraEffect, nil, "Solar Beam adds nothing")
  same(strike("POWER_HERB", "SKY_ATTACK").extraEffect.eff, "FLINCH", "Sky Attack can still make flinch")
  same(strike("POWER_HERB", "SKULL_BASH").user.stages.defense, 1, "Skull Bash still raises Defense")
  local user = { item = "POWER_HERB" }
  same(w.Engine.resolveMove(user, function()
    return w.hooks["battle.charge_required"](function() return false end, {})
  end), false, "another mod's no")
  same(user.item, "POWER_HERB", "does not use it")
end

testLengths()
testBigRoot()
testWideLens()
testPowerHerb()
print(("%d checks, %d failures"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)
