-- Driver: the four balls of the later games in a real Gen 3 game
-- (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/balls.lua
-- Buys each; the odds the menu gives are the throw's, on the first turn and
-- after it, asleep, by day, at night and in a cave of the game (with A Tale
-- Across the Sea, one of each region); catches with each, the Heal Ball's
-- whole again, in the party and in the box; saves.  Pictures of the three
-- frames, the bag and the summary in POKEPORT_SHOT_DIR, and with Advance
-- Battle its chip.  ADV_PHASE=2 (after a first run) continues that save;
-- ADV_PHASE=frames with DRIVER_SPEED=1 only catches, and looks for every
-- frame of the pictures, which a faster run skips.
-- Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR")
local again, frames = os.getenv("ADV_PHASE") == "2", os.getenv("ADV_PHASE") == "frames"
local QUICK, DUSK, HEAL, DREAM = 741, 742, 743, 744
local CATERPIE, METAGROSS, TYPHLOSION = 10, 400, 157
local ROUTE, CAVE, INSIDE = 3, 4, 8  -- pret's MAP_TYPE
local PREFIX = (version == "firered" or version == "leafgreen") and "^FR_" or "^"
local fails, checks, E = 0, 0, {}
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
  return cond
end
local function same(got, want, msg) return check(got == want, ("%s: %s, expected %s"):format(msg, got, want)) end

local MODULES = { Bag = "bag", Party = "party", Runtime = "runtime", Warp = "warp", Objects = "objects", Rtc = "rtc",
  Bridge = "battle_bridge", Battle = "battle.init", Ui = "battle.ui",
  Catching = "battle.catching", Open = "battle.ball_open" }

local function load(game)
  E.game = game
  for key, path in pairs(MODULES) do E[key] = require("src.core.game3." .. path) end
  E.Balls = assert(game.mods.exports.adv_items, "adv_items did not load").Balls
  E.Summary, E.BagMenu = require("src.ui.game3.summary_menu"), require("src.ui.game3.bag_menu")
end

local function session() return E.Runtime.getSession() end
local function shot(name) U.wait(3) U.shot(E.game, ("%s/%s_balls_%s.png"):format(dir, version, name)) end

local function untilTrue(button, done, times)
  for _ = 1, times or 260 do
    if done() then return true end
    if button then U.tap(E.game, button) end
    U.wait(8)
  end
  return done()
end

-- What the engine is told of every ball, and every picture it draws of ours.
local function listen()
  local odds, quad = E.Catching.catchOdds, E.Ui.ballQuad
  E.Catching.catchOdds = function(...)
    E.odds = odds(...)
    return E.odds
  end
  local try = E.Catching.tryCatch
  E.Catching.tryCatch = function(...)
    local caught, shakes = try(...)
    E.thrown = E.odds  -- before the next menu asks again
    if E.miss then return false, 1 end
    return caught, shakes
  end
  E.frames = {}
  E.Ui.ballQuad = function(picture, frame)
    if E.watch and picture and picture >= 100 then E.frames[picture .. "-" .. math.floor(frame or 0)] = true end
    return quad(picture, frame)
  end
end

local function atMenu() return E.Ui._mode == "menu" end

local function wild(species, level)
  E.Bridge.startWild(E.Runtime._mod, E.game, { species = species, level = level }, {})
  untilTrue(nil, E.Battle.isActive, 90)
  return check(untilTrue("a", atMenu), "a wild battle's menu")
end

local function stop()
  E.Bridge.finishPending("win")
  E.Bridge.reset()
  if E.Battle.reset then E.Battle.reset() end
  E.Ui._mode = "none"
  U.wait(60)
end

local function foe() return E.Battle.getState().enemy end
local function tenths(ball) return E.Catching.ballMultiplier(ball, foe(), E.Battle.getState(), session()) end

-- Throws as the bag does.  Takes a picture as each new frame shows.
local function throw(ball, name)
  E.watch, E.frames = true, {}
  E.Ui._pendingCommand = { kind = "bag", user = "player", itemId = ball }
  E.Ui._mode = "none"
  local shown = {}
  untilTrue(nil, function()
    for frame in pairs(E.frames) do
      if name and not shown[frame] then shown[frame] = true shot(name .. "_" .. frame) end
    end
    U.tap(E.game, "b")
    return atMenu() or not E.Battle.isActive()
  end, 900)
  E.watch = false
end

-- The menu's odds against the throw's, which always fails.
local function agree(ball, want, what)
  same(tenths(ball), want, what)
  local menu = E.Catching.catchOdds(ball, foe(), E.Battle.getState(), session())
  E.thrown, E.miss = nil, true
  local own = E.Battle.getState().player.mon
  own.hp = own.maxHp  -- it has to outlive the foe's turns
  throw(ball)
  E.miss = false
  same(E.thrown, menu, what .. ": the throw's odds are the menu's")
end

local function buy()
  local Shop, bag = require("src.ui.game3.shop_menu"), session().bag
  session().money = 90000
  local list = {}
  for i, ball in ipairs(E.Balls.ROWS) do list[i] = ball.number end
  Shop.show({ items = list, session = session() })
  U.wait(60)
  U.tap(E.game, "a")
  U.wait(90)
  for i, ball in ipairs(E.Balls.ROWS) do
    shot("shop" .. i)
    local before = session().money
    untilTrue("a", function() return E.Bag.get(bag, ball.number) == 1 end, 20)
    same(E.Bag.get(bag, ball.number), 1, ball.name .. " bought")
    same(before - session().money, ball.price, "for its price")
    U.wait(30)
    U.tap(E.game, "a")
    U.wait(60)
    U.tap(E.game, "down")
    U.wait(20)
    E.Bag.add(bag, ball.number, 30)
  end
  Shop.close()
  U.wait(30)
end

local function quickAndDream()
  if not wild(METAGROSS, 60) then return end
  shot("menu")
  agree(QUICK, 50, "Quick Ball, first turn")
  agree(QUICK, 10, "Quick Ball, second turn")
  same(tenths(DREAM), 10, "Dream Ball, awake")
  foe().status, foe().mon.status = "SLP", "SLP"
  agree(DREAM, 40, "Dream Ball, asleep")
  if E.Battle.isActive() then stop() end
end

local function atHour(hour)
  if E.Rtc.enabled(session()) then E.Rtc.calcLocalTimeOffset(session(), 1, hour, 0, 0) end
  local day = E.game.mods.exports.adv_day
  if day then day.setTime(hour, 0) end
  return E.Rtc.enabled(session()) or day ~= nil
end

local function dusk()
  for _, row in ipairs({ { 12, 10 }, { 19, 10 }, { 20, 30 }, { 3, 30 }, { 4, 10 } }) do
    local clock = atHour(row[1])
    if not wild(METAGROSS, 60) then return end
    same(tenths(DUSK), clock and row[2] or 10, ("Dusk Ball at %d:00%s"):format(row[1], clock and "" or ", no clock"))
    stop()
  end
  atHour(12)
end

local function go(map)
  untilTrue(nil, function() return not E.Warp.isBusy() end, 60)
  E.Warp.request(E.Runtime._mod, E.game, map, 5, 5, "down", {})
  untilTrue(nil, function() return E.Objects._mapId == map and not E.Warp.isBusy() end, 90)
  U.wait(30)
  return check(E.Objects._mapId == map, "in " .. map)
end

-- The first map of that kind (pret's MAP_TYPE), by name.
local function mapOf(kind)
  local first
  for id, def in pairs(E.game.data.maps) do
    if tonumber(def.mapType) == kind and id:find(PREFIX) and (not first or id < first) then first = id end
  end
  return first
end

local function inCave(name)
  if not go(name) or not wild(METAGROSS, 60) then return end
  same(tenths(DUSK), 30, "Dusk Ball at noon in " .. name)
  shot("cave_" .. name)
  stop()
end

local function caves()
  inCave(mapOf(CAVE))
  for name in (os.getenv("ADV_CAVES") or ""):gmatch("%S+") do inCave(name) end
  go(mapOf(INSIDE))
  atHour(23)
  if wild(METAGROSS, 60) then same(tenths(DUSK), 10, "Dusk Ball at 23:00 in a building") stop() end
  atHour(12)
end

-- Catches a weak one with no fuss; returns it.
local function catch(ball, party)
  if not wild(CATERPIE, 5) then return end
  local mon = foe().mon
  mon.hp, foe().status, mon.status = 1, "PSN", "PSN"
  if mon.pp then mon.pp[1] = 0 end
  local name = E.Balls.BY_NUMBER[ball]
  throw(ball, name)
  check(not E.Battle.isActive(), name .. " catches")
  for frame = 0, frames and 2 or -1 do check(E.frames[(ball - 641) .. "-" .. frame], name .. ", frame " .. frame) end
  untilTrue("b", function() return E.game.phase == "field" end, 20)
  U.wait(30)
  return party and session().party[#session().party]
end

local function maxPp(mon) return require("src.core.game3.pokemon").movePp(mon.moves[1]) end

local function catches()
  session().party = {}
  E.Party.giveMon(session(), TYPHLOSION, 100, "")
  for _, ball in ipairs(E.Balls.ROWS) do
    local mon = catch(ball.number, true)
    if not mon then return end
    same(mon.pokeball, ball.number, ball.id .. " is remembered")
    if ball.number == HEAL then
      check(mon.hp == mon.maxHp and mon.status == nil and mon.pp[1] == maxPp(mon), "healed: HP, status and PP")
    else
      check(mon.hp == 1 and mon.status ~= nil, ball.id .. " heals nobody")
    end
  end
end

local function catchToBox()
  E.Party.giveMon(session(), TYPHLOSION, 100, "")
  same(#session().party, 6, "the party is full")
  catch(HEAL)
  local found
  for _, box in pairs(session().storage.boxes) do
    for _, mon in pairs(type(box) == "table" and (box.mons or box.slots or box) or {}) do
      if type(mon) == "table" and mon.pokeball == HEAL then found = mon end
    end
  end
  check(found and found.status == nil and (found.hp == nil or found.hp == found.maxHp), "the box's is healed too")
end

local function pictures()
  for i = 2, 5 do
    local mon = session().party[i]
    E.Summary.openMenu(session().party, i, { session = session() })
    U.wait(60)
    shot("summary" .. mon.pokeball)
    E.Summary.close()
    U.wait(30)
  end
  E.BagMenu.show(session().bag, { session = session(), pocket = "POKE_BALLS" })
  U.wait(60)
  for i = 1, 4 do
    shot("bag" .. i)
    U.tap(E.game, "down")
    U.wait(12)
  end
  E.BagMenu.close()
  U.wait(30)
end

local function first()
  listen()
  E.Party.giveMon(session(), TYPHLOSION, 100, "")
  buy()
  go(mapOf(ROUTE))
  quickAndDream()
  dusk()
  caves()
  catches()
  catchToBox()
  pictures()
  check(E.game:saveGame(), "saved")
  U.wait(60)
end

local function onlyFrames()
  listen()
  E.Party.giveMon(session(), TYPHLOSION, 100, "")
  for _, ball in ipairs(E.Balls.ROWS) do
    E.Bag.add(session().bag, ball.number, 5)
    catch(ball.number)
  end
end

local function second()
  untilTrue("b", function() return session() and #session().party == 6 end, 100)
  for i, ball in ipairs(E.Balls.ROWS) do
    same(session().party[i + 1].pokeball, ball.number, ball.id .. " after continuing")
    check(E.Bag.get(session().bag, ball.number) > 0, "and in the bag")
  end
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction(again and { action = "continue" } or { action = "new_game", name = "ADV" })
  U.wait(240)
  local ok, err = xpcall(function()
    load(game)
    local part = again and second or frames and onlyFrames or first
    part()
  end, debug.traceback)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
