-- The rules of the effort values, the screen's buttons, the walk to the
-- wall and who pays (adv_training/src).  The people in a real game are the
-- driver's job (tests/drivers/visits.lua).
package.path = "./?.lua;" .. package.path
local t = require("shared.tests.kit").new()
local Stats = require("adv_training.src.Stats")
local Effort = require("adv_training.src.Effort")
local Trainer = require("adv_training.src.Trainer")
local Meeting = require("adv_training.src.Meeting")
local Visits = require("adv_training.src.Visits")
local Family = require("adv_training.src.Family")

local function same(got, want, msg) t.check(got == want, ("%s: %s, expected %s"):format(msg, tostring(got), want)) end
local function values(hp, atk, def, spa, spd, spe)
  return { hp = hp, atk = atk, def = def or 0, spa = spa or 0, spd = spd or 0, spe = spe or 0 }
end

local function testEffort()
  same(Effort.step(values(0, 0), "atk", 1), 4, "a step up")
  same(Effort.step(values(0, 5), "atk", 1), 8, "up to the next multiple of four")
  same(Effort.step(values(0, 5), "atk", -1), 4, "down to the one before")
  same(Effort.step(values(0, 252), "atk", 1), 252, "252 at most")
  same(Effort.step(values(0, 255), "atk", 1), 255, "what the game took over 252 stays")
  same(Effort.step(values(0, 255), "atk", -1), 252, "and goes back to 252")
  same(Effort.step(values(0, 0), "atk", -1), 0, "nothing under 0")
  same(Effort.step(values(252, 252, 4), "spe", 1), 0, "no room for more than 510")
  same(Effort.step(values(252, 252, 0), "spe", 1), 4, "room for the last four")
  same(Effort.jump(values(0, 48), "atk"), 0, "SELECT empties it")
  same(Effort.jump(values(0, 0), "atk"), 252, "SELECT fills it")
  same(Effort.jump(values(252, 0, 201), "atk"), 56, "with what room there is")
  same(Effort.jump(values(255, 0, 255), "atk"), 0, "or none")
end

local function testStats()
  same(table.concat({ Stats.ofNature(3) }, " "), "atk spa", "Adamant")
  same(table.concat({ Stats.ofNature(10) }, " "), "spe atk", "Timid")
  same(Stats.ofNature(12), nil, "Serious is neutral")
  local most = 100
  local Pokemon = { applyStats = function(mon) mon.maxHp = most end }
  local function hpAfter(hp, maxHp, new)
    local mon, changed = { hp = hp, maxHp = maxHp }, false
    most = new
    Stats.rework(Pokemon, mon, function() changed = true end)
    return changed and mon.hp
  end
  same(hpAfter(90, 100, 120), 110, "the lost HP stays lost")
  same(hpAfter(0, 100, 120), 0, "a fainted one stays so")
  same(hpAfter(5, 100, 80), 1, "nobody faints")
end

local function newScreen(evs)
  local log = { applied = nil, done = {} }
  local screen = Trainer.new({
    calc = function() return {} end, sound = function() end, close = function() log.closed = true end,
    apply = function(_, _, new) log.applied = new end,
  }, Effort, { evs = evs }, {}, function(changed) log.done[#log.done + 1] = changed end)
  return screen, log
end

local function press(screen, button, frames)
  for frame = 1, frames or 1 do
    screen:handleInput({ wasPressed = function(_, b) return b == button and frame == 1 end,
      isDown = function(_, b) return b == button end })
  end
end

local function testScreen()
  local evs = values(10, 20)
  local screen, log = newScreen(evs)
  press(screen, "a")
  t.check(log.closed and log.done[1] == false and not log.applied, "nothing changed: out, for free")
  screen, log = newScreen(evs)
  press(screen, "select")
  press(screen, "a")
  t.check(screen.asking == 1 and not log.closed, "it asks before paying")
  press(screen, "b")
  press(screen, "a")
  press(screen, "down")
  press(screen, "a")
  t.check(not screen.asking and not log.closed, "NO goes back to the bars")
  press(screen, "a")
  press(screen, "a")
  t.check(log.applied and log.applied.hp == 0 and log.done[1] == true and #log.done == 1, "YES pays, once")
  same(evs.hp, 10, "the screen itself writes nothing")
  screen = newScreen(evs)
  press(screen, "up")
  same(screen.cursor, 6, "up from the first row is the last")
  press(screen, "right", 29)
  same(screen.values.spe, 16, "held, it repeats")
end

local function testWalk()
  local function walk(from, to)
    local x, y, path = from[1], from[2], Meeting.path(from, to)
    for _, byte in ipairs(path) do
      if byte == 0x10 then y = y + 1 elseif byte == 0x11 then y = y - 1 elseif byte == 0x13 then x = x + 1 end
    end
    same(x .. "," .. y, to[1] .. "," .. to[2], "the walk ends in its place")
    same(path[#path], 0x02, "looking left")
  end
  walk({ 7, 7 }, { 13, 3 })
  walk({ 6, 6 }, { 14, 4 })
  walk({ 5, 6 }, { 13, 5 })
end

local function testMeetingOnce()
  local bundle = { events = { MAP = {} }, scripts = {}, text = {} }
  Meeting.prepare(bundle, "MAP", { 9 }, { { 13, 3 } }, { "one", "two" }, function(s) return s end)
  local rows = bundle.events.MAP.mapScripts.onFrame
  same(#rows, 1, "one script waits at the door")
  same(bundle.text[Meeting.KEY .. ":2"], "two", "with its words")
  Meeting.withdraw(bundle, "MAP")
  same(#rows, 0, "and is taken out")
end

local function newVisits(money, cheap)
  local w = { session = { money = money, party = { { evs = {} }, { egg = true } } }, changed = true }
  w.visits = Visits.new({
    isEgg = function(mon) return mon.egg end, session = function() return w.session end,
    setVar = function(_, _, value) w.result = value end, cheap = function() return cheap end,
    open = function(_, _, done) w.opened = true; done(w.changed) end,
  }, Family)
  function w.go(slot)
    w.visits:start(Family.ROWS[1], {}, { chooseParty = function(_, done) done(slot) end }, function() end)
    return w.result
  end
  return w
end

local function testVisits()
  local R = Visits.RESULTS
  local w = newVisits(600)
  same(w.go(0), R.DONE, "a visit")
  same(w.session.money, 100, "costs 500")
  same(w.go(0), R.POOR, "then there is not enough")
  w = newVisits(100, true)
  same(w.go(0), R.DONE, "CHEAP takes the last 100")
  same(w.session.money, 0, "and no more")
  w = newVisits(600)
  same(w.go(nil), R.CANCELLED, "nobody chosen")
  same(w.go(1), R.EGG, "an Egg")
  t.check(not w.opened, "without the screen")
  w.changed = false
  same(w.go(0), R.CANCELLED, "nothing changed")
  same(w.session.money, 600, "all of it for free")
end

testEffort()
testStats()
testScreen()
testWalk()
testMeetingOnce()
testVisits()
t.finish()
