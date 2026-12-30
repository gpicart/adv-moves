-- The rules of the effort values, the screen's buttons, the walk to the
-- wall and who pays (adv_learn/src/training).  The people in a real game are the
-- driver's job (tests/drivers/training.lua).
package.path = "./?.lua;" .. package.path
local t = require("shared.tests.kit").new()
local Stats = require("adv_learn.src.training.Stats")
local Effort = require("adv_learn.src.training.Effort")
local Talent = require("adv_learn.src.training.Talent")
local Natures = require("adv_learn.src.training.Natures")
local NatureTable = require("adv_learn.src.training.NatureTable")
local Trainer = require("adv_learn.src.training.Trainer")
local Meeting = require("adv_learn.src.training.Meeting")
local Visits = require("adv_learn.src.training.Visits")
local Family = require("adv_learn.src.training.Family")
local Places = require("adv_learn.src.training.Places")
local Coach = require("adv_learn.src.training.Coach")

local function same(got, want, msg) t.check(got == want, ("%s: %s, expected %s"):format(msg, tostring(got), want)) end
local function values(hp, atk, def, spa, spd, spe)
  return { hp = hp, atk = atk, def = def or 0, spa = spa or 0, spd = spd or 0, spe = spe or 0 }
end

local function testEffort()
  same(Effort.step(values(0, 0), "atk", 1), 1, "a step up")
  same(Effort.step(values(0, 5), "atk", 1), 6, "from any number")
  same(Effort.step(values(0, 5), "atk", -1), 4, "and down")
  same(Effort.step(values(0, 252), "atk", 1), 252, "252 at most")
  same(Effort.step(values(0, 255), "atk", 1), 255, "what the game took over 252 stays")
  same(Effort.step(values(0, 255), "atk", -1), 252, "and goes back to 252")
  same(Effort.step(values(0, 0), "atk", -1), 0, "nothing under 0")
  same(Effort.step(values(252, 252, 4), "spe", 1), 1, "508 is not the end")
  same(Effort.step(values(252, 252, 6), "spe", 1), 0, "no room for more than 510")
  same(Effort.step(values(252, 252, 4), "spe", 1, Effort.FAST), 2, "fast, only what is left")
  same(Effort.step(values(0, 3), "atk", -1, Effort.FAST), 0, "fast, down to 0")
  same(Effort.jump(values(0, 48), "atk"), 0, "SELECT empties it")
  same(Effort.jump(values(0, 0), "atk"), 252, "SELECT fills it")
  same(Effort.jump(values(252, 0, 201), "atk"), 57, "with what room there is")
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

local function newScreen(evs, money)
  local log = { applied = nil, done = {} }
  local screen = Trainer.new({
    calc = function() return {} end, sound = function() end, close = function() log.closed = true end,
    apply = function(_, _, new) log.applied = new end,
  }, Effort, { evs = evs }, {
    bill = function(count) log.count = count; return 500 end, money = function() return money or 500 end,
  }, function(cost) log.done[#log.done + 1] = cost or "free" end)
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
  t.check(log.closed and log.done[1] == "free" and not log.applied, "nothing changed: out, for free")
  screen, log = newScreen(evs)
  press(screen, "select")
  press(screen, "a")
  t.check(screen.question.cost == 500 and not log.closed, "it asks before paying")
  press(screen, "b")
  press(screen, "a")
  press(screen, "down")
  press(screen, "a")
  t.check(not screen.question.cost and not log.closed, "NO goes back to the bars")
  press(screen, "a")
  press(screen, "a")
  t.check(log.applied and log.applied.hp == 0 and log.done[1] == 500 and #log.done == 1, "YES pays, once")
  same(log.count, 1, "for one stat")
  screen, log = newScreen(evs, 499)
  press(screen, "select")
  press(screen, "a")
  press(screen, "a")
  t.check(not log.closed and not screen.question.cost, "without the money it only says so")
  same(evs.hp, 10, "the screen itself writes nothing")
  screen = newScreen(evs)
  press(screen, "up")
  same(screen.cursor, 6, "up from the first row is the last")
  press(screen, "right", 29)
  same(screen.values.spe, 4, "held, it repeats")
  screen = newScreen(evs)
  press(screen, "right", 50)
  same(screen.values.hp, 21, "one by one at first")
  screen = newScreen(evs)
  press(screen, "right", 240)
  same(screen.values.hp, 252, "and all the way in four seconds")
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

local function testTalent()
  same(Talent.step(values(0, 31), "atk", 1), 31, "31 at most")
  same(Talent.step(values(0, 0), "atk", -1), 0, "0 at least")
  same(Talent.jump(values(0, 14), "atk"), 31, "SELECT is 31")
  same(Talent.jump(values(0, 31), "atk"), 0, "and then 0")
  local kind, power = Talent.hiddenPower(values(31, 31, 31, 31, 31, 31))
  same(Talent.TYPES[kind][1] .. power, "DARK70", "Hidden Power with 31 in all")
  kind, power = Talent.hiddenPower(values(31, 30, 30, 31, 31, 31))
  same(Talent.TYPES[kind][1] .. power, "ICE70", "the best one of Ice")
end

-- Numbers of every kind: the search keeps what `same` asks, and the
-- ability's bit and the shininess by itself.
local function testNatureSearch()
  local bit = require("bit")
  local function shiny(p) return bit.bxor(math.floor(p / 65536), p % 65536) end
  local seed = 12345
  for _ = 1, 200 do
    seed = (seed * 1103515245 + 12345) % 4294967296
    local p, nature = seed, seed % 97 % 25
    local q = Natures.find(p, nature, function(n) return n % 256 == p % 256 end)
    if not t.check(q and q % 25 == nature and q % 256 == p % 256
      and math.floor(shiny(q) / 8) == math.floor(shiny(p) / 8), p .. " to nature " .. nature) then return end
  end
  local wide = Natures.find(77, 3, function(n) return n % 256 ~= 77 end)
  t.check(wide and wide % 2 == 1 and wide % 25 == 3, "and looks further when it must")
  same(Natures.find(77, 3, function() return false end), nil, "none will do")
end

local function testNatureTable()
  local log = { done = {} }
  local function open(works)
    log = { done = {} }
    return NatureTable.new({
      calcNature = function() return {} end, sound = function() end, close = function() end,
      changeNature = function(_, nature) log.nature = nature; return works end,
    }, {}, { natureId = 0, bill = function() return 500 end, money = function() return 500 end },
    function(cost, stuck) log.done = { cost, stuck } end)
  end
  local table_ = open(true)
  press(table_, "left")
  same(table_.nature, 4, "left of the first is the row's last")
  press(table_, "up")
  same(table_.nature, 24, "up of the first row is the last")
  press(table_, "a")
  press(table_, "a")
  t.check(log.nature == 24 and log.done[1] == 500, "a nature for its price")
  table_ = open(false)
  press(table_, "down")
  press(table_, "a")
  press(table_, "a")
  t.check(log.done[1] == nil and log.done[2] == true, "free when it can't be done")
end

local function newVisits(money, cheap, isHalf)
  local w = { session = { money = money, party = { { evs = {} }, { egg = true } } }, count = 1 }
  w.visits = Visits.new({
    isEgg = function(mon) return mon.egg end, session = function() return w.session end,
    setVar = function(_, _, value) w.result = value end, cheap = function() return cheap end,
    discounted = function(price) return isHalf and price / 2 or price end,
    greet = function() return false end, point = function(mon) w.pointed = mon end,
    open = function(_, _, offer, done) w.opened = true; done(w.count and offer.bill(w.count), w.stuck) end,
  }, Family)
  -- Chooses `slot`; asked again, `w.second`, or nobody.
  function w.go(slot, who)
    w.asked = 0
    w.visits:start(Family.ROWS[who or 1], {}, { chooseParty = function(_, done)
      w.asked = w.asked + 1
      if w.asked == 1 then return done(slot) end
      done(w.asked == 2 and w.second or nil)
    end }, function() end)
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
  w.count = nil
  same(w.go(0), R.CANCELLED, "nothing changed")
  same(w.asked, 2, "chooses again, and B there ends it")
  t.check(w.pointed == w.session.party[1], "the cursor on who was chosen")
  w.second = 1
  same(w.go(0), R.EGG, "another one after going back")
  w.stuck = true
  same(w.go(0), R.STUCK, "nothing could be changed")
  same(w.asked, 1, "and it ends there")
  same(w.session.money, 600, "all of it for free")
  w = newVisits(9000)
  w.count = 3
  w.go(0, 2)
  same(w.session.money, 6000, "Mr. IV charges for each stat")
  w = newVisits(9000, true)
  w.count = 3
  w.go(0, 2)
  same(w.session.money, 8900, "but not with CHEAP")
  w = newVisits(250, false, true)
  same(w.go(0), R.DONE, "another mod's discount")
  same(w.session.money, 0, "costs 250")
  w = newVisits(100, true, true)
  w.go(0)
  same(w.session.money, 0, "CHEAP stays at 100")
end

-- A map of a region with a game, one of Johto, and a game of one region.
local function testPlaces()
  local kanto = { id = "kanto", badges = function() return 5 end }
  local World = {
    regionOf = function(find, mapId) return find and mapId == "FR_MAP" and kanto or nil end,
    badgeCount = function() return 7 end,
  }
  local johto = { id = "johto", badges = function() return 3 end, owns = function(mapId) return mapId == "JO_MAP" end }
  local function find() return { exports = { drawnRegions = function() return { johto } end } } end
  same(Places.regionId(World, find, "FR_MAP"), "kanto", "a region with a game")
  same(Places.badges(World, find, "FR_MAP"), 5, "and its badges")
  same(Places.regionId(World, find, "JO_MAP"), "johto", "Johto")
  same(Places.badges(World, find, "JO_MAP"), 3, "its own badges, not the game's")
  same(Places.regionId(World, nil, "MAP"), nil, "a game of one region")
  same(Places.badges(World, nil, "MAP"), 7, "the game's badges")
  same(Family.wallAt("JO_GOLDENROD_CENTER"), 14, "Goldenrod's wall")
end

-- The three in one: every jump goes somewhere and every text is written.
local function testCoach()
  local bundle, lists, allow = { scripts = {}, text = {} }, {}, {}
  local coach = Coach.install({
    Visits = Visits, visits = newVisits(600).visits, rows = Family.ROWS, needed = Family.BADGES,
    Natives = { ALLOW = allow }, Multichoice = { LISTS = lists }, toText = function(s) return s end,
    bundle = function() return bundle end, on = function() return true end,
    badges = function(mapId) return mapId == "FR_HOME" and 1 or 5 end,
  })
  same(coach.missing("FR_HOME"), 2, "two badges to go")
  same(coach.missing("JO_HOME"), 0, "none in the other region")
  same(table.concat(lists[Coach.MENU] and {} or { coach.script() }), Coach.KEY, "their script")
  same(table.concat(lists[Coach.MENU].labels, ","), "EFFORT,TALENT,NATURE,CANCEL", "the menu")
  for key, rows in pairs(bundle.scripts) do
    for _, row in ipairs(rows) do
      if row.op == "goto_if" then t.check(bundle.scripts[row[2]], key .. " goes to " .. row[2]) end
      if row.op == "goto" then t.check(bundle.scripts[row[1]], key .. " goes to " .. row[1]) end
      if row.op == "message" then t.check(bundle.text[row[1]], key .. " says " .. row[1]) end
    end
  end
  for i, words in ipairs({ "¥500 for each POKéMON", "¥1000 for each stat", "¥500 for each POKéMON" }) do
    local ctx = { stringVars = {} }
    allow["native:" .. Coach.NATIVE + i](ctx)
    same(ctx.stringVars[1], words, "the price of " .. Family.ROWS[i].id)
    same(bundle.scripts[Coach.KEY .. ":" .. Family.ROWS[i].id][5].op, "yesnobox", "asks first")
  end
end

testCoach()
testEffort()
testStats()
testScreen()
testWalk()
testMeetingOnce()
testTalent()
testNatureSearch()
testNatureTable()
testVisits()
testPlaces()
t.finish()
