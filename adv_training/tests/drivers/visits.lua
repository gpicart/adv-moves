-- Driver: Mr. EV in a real Gen 3 game (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_training/tests/drivers/visits.lua
-- Nobody with two badges; with three, coming in by the door, the meeting and
-- the walk to the wall, once; a visit with the buttons (paying, going back,
-- without money, an Egg), CHEAP and OFF; saves inside the center.  Pictures
-- in POKEPORT_SHOT_DIR.  ADV_PHASE=2 (after a first run) continues that
-- save.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR")
local again = os.getenv("ADV_PHASE") == "2"
local KANTO = version == "firered" or version == "leafgreen"
local fails, checks, E = 0, 0, {}
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end
local function shot(game, name) U.shot(game, ("%s/%s_visits_%s.png"):format(dir, version, name)) end

local function load(game)
  E.Runtime, E.Objects = require("src.core.game3.runtime"), require("src.core.game3.objects")
  E.Warp, E.Space = require("src.core.game3.warp"), require("src.core.game3.scripting.space")
  E.Flags, E.Choice = require("src.core.game3.scripting.flags"), require("src.ui.game3.choice")
  E.Party, E.PartyMenu = require("src.core.game3.party"), require("src.ui.game3.party_menu")
  E.Pokemon, E.Message = require("src.core.game3.pokemon"), require("src.ui.game3.message")
  E.Player, E.Stack = require("src.core.game3.player"), require("src.ui.game3.stack")
  local exports = assert(game.mods.exports.adv_training, "adv_training did not load")
  E.Family, E.People = exports.Family, exports.People
end

local function setBadges(n)
  for i = 1, 8 do E.Flags.setBadge(E.Space.getStore(), i, i <= n) end
end

local function settled(map)
  for _ = 1, 600 do
    U.wait(1)
    if E.Objects._mapId == map and not E.Warp.isBusy() then return true end
  end
end

local function go(game, map, x, y, facing)
  for _ = 1, 300 do if not E.Warp.isBusy() then break end U.wait(1) end
  E.Warp.request(E.Runtime._mod, game, map, x, y, facing or "up", {})
  settled(map)
  U.wait(30)
end

-- The center, its city and the door between them.
local function findPlaces(game)
  for map in pairs(E.Space.bundle.events) do
    if E.Family.wallAt(map) then E.center, E.wall = map, E.Family.wallAt(map) end
  end
  E.city = E.center:gsub("_POKEMON_CENTER_1F", "")
  for _, warp in ipairs(game.data.maps[E.city].warps) do
    if warp.destMap == E.center then E.door = warp end
  end
end

local function family()
  local list = {}
  for _, def in ipairs(E.Objects.runtimeByMap[E.center] or {}) do
    if def.owner == E.People.OWNER then list[#list + 1] = E.Objects._byId[def.localId] end
  end
  return list
end

local function busy() return E.Space.getVm():isRunning() end

-- One step in a direction; the first press may only turn the player.
local function step(game, way)
  local x, y = E.Player.cellX, E.Player.cellY
  for _ = 1, 3 do
    U.hold(game, way, 3)
    U.wait(20)
    if E.Player.cellX ~= x or E.Player.cellY ~= y then return true end
  end
  return false
end

-- From the street, through the door, as a player would.
local function comeIn(game)
  go(game, E.city, E.door.x, E.door.y + 1)
  for _ = 1, 200 do
    U.hold(game, "up", 1)
    if E.Objects._mapId == E.center then break end
  end
  settled(E.center)
  for _ = 1, 90 do
    if busy() then break end
    U.wait(1)
  end
end

-- Presses A until `stop()`, giving the words time to be written.
local function talkUntil(game, stop)
  for _ = 1, 60 do
    if stop() then return true end
    U.wait(25)
    if stop() then return true end
    U.tap(game, "a")
  end
end

local function atWall(msg)
  local list = family()
  for i, person in ipairs(list) do
    check(person.cellX == E.wall and person.cellY == E.Family.TOP + i - 1 and person.facing == "left",
      ("%s: %d at %d,%d looking %s"):format(msg, i, person.cellX, person.cellY, tostring(person.facing)))
  end
  check(#list == #E.Family.ROWS, msg .. ": everybody is there")
end

local function checkMeeting(game)
  setBadges(2)
  comeIn(game)
  check(#family() == 0 and not busy(), "two badges: nobody")
  setBadges(3)
  comeIn(game)
  check(busy(), "three badges: the meeting starts at the door")
  for box = 1, #E.Family.MEETING do
    for _ = 1, 400 do
      U.wait(1)
      if E.Message.isWaiting() then break end
    end
    U.wait(5)
    shot(game, "meeting" .. box)
    U.tap(game, "a")
    U.wait(5)
  end
  U.wait(60)
  shot(game, "walk")
  for _ = 1, 600 do if not busy() then break end U.wait(1) end
  check(not busy(), "the meeting ends")
  atWall("after the meeting")
  check(step(game, "up") and E.Player.cellY < 8, "the player is free")
  comeIn(game)
  check(not busy(), "the second time there is no meeting")
  atWall("the second time")
end

local function newParty()
  local session = E.Runtime.getSession()
  session.party = {}
  E.Party.giveMon(session, KANTO and 6 or 285, 50)
  E.Party.giveEgg(session, 25)
  return session.party[1]
end

local function train(mon)
  mon.evs = { hp = 62, atk = 48, def = 30, spa = 12, spd = 20, spe = 71 }
  E.Pokemon.applyStats(mon)
  mon.hp = mon.maxHp - 30
end

-- To the cell beside the person of a row; somebody who wanders may be in
-- the way for a while.
local function walkTo(game, row)
  local column, corridor = E.wall - 1, E.Family.TOP + 1
  for _ = 1, 60 do
    local x, y = E.Player.cellX, E.Player.cellY
    if x == column and y == row then break end
    local goal = x == column and row or corridor
    local moved = y ~= goal and step(game, y > goal and "up" or "down")
      or x < column and step(game, "right")
    if not moved then U.wait(40) end
  end
  check(E.Player.cellX == column and E.Player.cellY == row, "the player walks up to them")
  U.hold(game, "right", 3)
  U.wait(20)
end

local function onScreen() return E.Stack.has("adv_training") end
local function party() return E.PartyMenu.open or E.Stack.has("party") end

-- Says hello and YES, and picks a Pokemon.
local function ask(game, slot)
  talkUntil(game, function() return E.Choice.active end)
  U.wait(10)
  if slot == 1 then shot(game, "hello") end
  U.tap(game, "a")
  for _ = 1, 120 do if party() or E.Message.isOpen() then break end U.wait(1) end
  U.wait(60)
  if not party() then return end
  for _ = 2, slot do U.tap(game, "down") U.wait(10) end
  U.tap(game, "a")
  for _ = 1, 200 do if onScreen() or E.Message.isWaiting() then break end U.wait(1) end
  U.wait(10)
end

local function finish(game)
  talkUntil(game, function() return not busy() end)
  U.wait(20)
end

local function press(game, ...)
  for _, button in ipairs({ ... }) do U.tap(game, button) U.wait(6) end
end

local function checkPaying(game, mon, price)
  local session = E.Runtime.getSession()
  train(mon)
  session.money = 3000
  ask(game, 1)
  check(onScreen(), "the screen opens")
  shot(game, "screen")
  press(game, "select", "down", "select", "select")  -- HP to 0; ATTACK to 0, and all
  check(mon.evs.hp == 62, "nothing changes before paying")
  shot(game, "changed")
  press(game, "a")
  shot(game, "question")
  local attack = mon.attack
  press(game, "a")
  check(mon.evs.hp == 0 and mon.evs.atk == 252 and mon.evs.spe == 71, "the effort is moved")
  check(mon.attack > attack and mon.hp == mon.maxHp - 30, "stats worked out, the lost HP stays lost")
  check(session.money == 3000 - price, "it costs " .. 3000 - session.money)
  U.wait(60)
  shot(game, "done")
  finish(game)
end

local function checkFree(game, mon)
  local session = E.Runtime.getSession()
  local money = session.money
  ask(game, 1)
  press(game, "select", "a", "down", "a", "b")
  check(not onScreen() and session.money == money and mon.evs.hp == 0, "NO and then B: nothing, for free")
  finish(game)
  ask(game, 2)
  check(not onScreen() and session.money == money, "an Egg is refused")
  finish(game)
  session.money = 99
  ask(game, 1)
  check(not onScreen() and not party() and session.money == 99, "without money there is no visit")
  finish(game)
  check(not busy(), "the talk ends")
end

local function setTrainers(game, value)
  local options = game.options
  options.modOptions = options.modOptions or {}
  options.modOptions.adv_training = options.modOptions.adv_training or {}
  options.modOptions.adv_training.trainers = value
  game.mods.modOptions.adv_training = options.modOptions.adv_training
end

local function first(game)
  setTrainers(game, "normal")
  checkMeeting(game)
  local mon = newParty()
  walkTo(game, E.Family.TOP)
  shot(game, "wall")
  checkPaying(game, mon, 500)
  checkFree(game, mon)
  setTrainers(game, "cheap")
  checkPaying(game, mon, 100)
  setTrainers(game, "off")
  comeIn(game)
  check(#family() == 0, "OFF: nobody")
  setTrainers(game, "normal")
  comeIn(game)
  check(game:saveGame(), "saved inside the center")
  U.wait(60)
end

local function second()
  check(not busy(), "no meeting after continuing")
  atWall("after continuing")
  check(E.Runtime.getSession().party[1].evs.atk == 252, "the effort is as it was left")
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction(again and { action = "continue" } or { action = "new_game", name = "ADV" })
  U.wait(240)
  load(game)
  for _ = 1, 900 do if E.Space.getVm() and E.Objects._mapId then break end U.wait(1) end
  findPlaces(game)
  local ok, err = pcall(again and second or first, game)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
