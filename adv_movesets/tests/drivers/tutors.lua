-- Driver: the tutors of the new moves in a real Gen 3 game
-- (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_movesets/tests/drivers/tutors.lua
-- The first comes up to the player and introduces themselves, once;
-- ADV_ASKED=1: not by the door, so on being talked to.  Each of the five:
-- absent with a badge too few, there with enough, in our colour, and their
-- menu opens; the first teaches with the buttons, twice, and refuses who
-- can't learn.  Pictures in POKEPORT_SHOT_DIR.  ADV_PHASE=2 (after a first
-- run) continues that save in front of a tutor.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR")
local again = os.getenv("ADV_PHASE") == "2"
local BUTTERFREE, CATERPIE = 12, 10
local fails, checks, E = 0, 0, {}
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end

local function load(game)
  E.Runtime, E.Objects = require("src.core.game3.runtime"), require("src.core.game3.objects")
  E.Warp, E.Space = require("src.core.game3.warp"), require("src.core.game3.scripting.space")
  E.Flags, E.Choice = require("src.core.game3.scripting.flags"), require("src.ui.game3.choice")
  E.Party, E.PartyMenu = require("src.core.game3.party"), require("src.ui.game3.party_menu")
  E.Pokemon, E.Ow = require("src.core.game3.pokemon"), require("src.core.game3.ow_sprites")
  E.Message, E.Learn = require("src.ui.game3.message"), require("src.core.game3.move_learn")
  local exports = assert(game.mods.exports.adv_movesets, "adv_movesets did not load")
  E.Tutors, E.lessons = exports.Tutors, exports.tutorMoves
end

local function setBadges(n)
  for i = 1, 8 do E.Flags.setBadge(E.Space.getStore(), i, i <= n) end
end

local function places()
  local list = {}
  for map in pairs(E.Space.bundle.events) do
    local place = E.Tutors.at(map)
    if place then list[place[1]] = { map = map, x = place[2], y = place[3] } end
  end
  return list
end

local function go(game, map, x, y, facing)
  for _ = 1, 300 do if not E.Warp.isBusy() then break end U.wait(1) end
  E.Warp.request(E.Runtime._mod, game, map, x, y, facing or "up", {})
  for _ = 1, 400 do
    U.wait(1)
    if E.Objects._mapId == map and not E.Warp.isBusy() then break end
  end
  U.wait(30)
end

-- Walks up to a tutor as a player would: from below at the League, where
-- the floor is open, and from the left at the centers, which have a table
-- below them.  Returns whether that ended beside them.
local function walkTo(game, place)
  local open = E.Tutors.at(place.map)[1] == 5
  local dx, dy, key = open and 0 or -1, open and 1 or 0, open and "up" or "right"
  go(game, place.map, place.x + 2 * dx, place.y + 2 * dy, key)
  U.hold(game, key, 40)
  U.wait(20)
  local Player = require("src.core.game3.player")
  return Player.cellX == place.x + dx and Player.cellY == place.y + dy
end

local function shot(game, name)
  if dir then U.still(game, ("%s/%s_tutors_%s.png"):format(dir, version, name)) end
end

local function tutorHere(place)
  local object = E.Objects.at(place.x, place.y)
  return object and object.def and object.def.owner == E.Tutors.OWNER and object.graphicsId == E.Tutors.GRAPHICS
end

local function openMenu(game)
  for _ = 1, 30 do
    if E.Choice.active then break end
    U.tap(game, "a")
    U.wait(30)
  end
  return E.Choice.active and #E.Choice.options or 0
end

local function finish(game)
  for _ = 1, 30 do
    if not (E.Choice.active or E.PartyMenu.open or E.Message.open) then break end
    U.tap(game, "b")
    U.wait(20)
  end
  U.wait(20)
end

-- The first one talked to introduces themselves, page by page, and tells
-- where the others are; the next time the greeting is one page.
local function checkIntro(game, place)
  local pages = {}
  for visit = 1, 2 do
    walkTo(game, place)
    pages[visit] = 0
    while not E.Choice.active and pages[visit] < 20 do
      U.tap(game, "a")
      U.wait(260)  -- a whole page
      pages[visit] = pages[visit] + 1
      if visit == 1 then shot(game, "intro" .. pages[visit]) end
    end
    finish(game)
  end
  check(pages[1] >= 7 and pages[2] <= 3, ("the introduction takes %d presses, the next greeting %d"):format(
    pages[1], pages[2]))
end

-- Comes in by the door for the first time in the save: the tutor walks up,
-- introduces themselves and goes back; the next time in, nobody moves.
local function checkVisit(game, place)
  local city = place.map:gsub("_POKEMON_CENTER_1F", "")
  local door
  for _, warp in ipairs(game.data.maps[city].warps) do if warp.destMap == place.map then door = warp end end
  local function busy() return E.Space.getVm():isRunning() end
  local function comeIn()
    go(game, city, door.x, door.y + 1)
    for _ = 1, 200 do
      U.hold(game, "up", 1)
      if E.Objects._mapId == place.map then break end
    end
    for _ = 1, 150 do if busy() then return true end U.wait(1) end
  end
  check(comeIn(), "by the door: the first tutor comes")
  U.wait(40)
  shot(game, "visit_walk")
  for _ = 1, 400 do if E.Message.open then break end U.wait(1) end
  local Player = require("src.core.game3.player")
  local tutor = E.Objects.at(Player.cellX, Player.cellY - 1)
  check(tutor and tutor.def.owner == E.Tutors.OWNER, "and stands in front of the player")
  for page = 1, 20 do
    U.wait(260)
    shot(game, "visit" .. page)
    U.tap(game, "a")
    U.wait(10)
    if not E.Message.open then break end
  end
  for _ = 1, 400 do if not busy() then break end U.wait(1) end
  check(not busy() and tutorHere(place), "then goes back to their place")
  check(not comeIn(), "the next time in nobody comes")
end

local function checkPlaces(game)
  local list = places()
  setBadges(0)
  if os.getenv("ADV_ASKED") then checkIntro(game, list[1]) else checkVisit(game, list[1]) end
  check(#list == 5, #list .. " places")
  for i, place in ipairs(list) do
    local row = E.Tutors.ROWS[i]
    if row.badges > 0 then
      setBadges(row.badges - 1)
      go(game, place.map, place.x - 1, place.y)
      check(not tutorHere(place), ("%s: nobody with %d badges"):format(place.map, row.badges - 1))
      go(game, list[i % 5 + 1].map, list[i % 5 + 1].x - 1, list[i % 5 + 1].y)
    end
    setBadges(row.badges)
    check(walkTo(game, place), place.map .. ": walked up to them")
    check(tutorHere(place), ("%s: there with %d"):format(place.map, row.badges))
    check(E.Ow.objectPaletteKey(E.Tutors.GRAPHICS) ~= nil, "in our colour")
    local options = openMenu(game)
    check(options == #row.moves + 1, "the menu has " .. options .. " rows")
    U.wait(20)
    shot(game, "menu" .. i)
    finish(game)
  end
  return list
end

-- The first tutor's first move to the party's Pokemon in `slot`.
local function learn(game, slot, picture)
  openMenu(game)
  U.tap(game, "a")
  for _ = 1, 20 do U.wait(10); if E.PartyMenu.open then break end end
  U.wait(60)
  for _ = 2, slot do U.tap(game, "down"); U.wait(15) end
  if picture then shot(game, "party") end
  U.tap(game, "a")
  for _ = 1, 40 do
    U.wait(20)
    if not E.PartyMenu.open then break end
    U.tap(game, "a")
  end
  U.wait(40)
  if picture then shot(game, "bye") end
  finish(game)
end

local function learner(session, slot, species, moves)
  local mon = session.party[slot]
  if not mon then
    E.Party.giveMon(session, species, 30, "ADV" .. slot)
    mon = session.party[slot]
  end
  mon.moves, mon.pp, mon.maxPp = {}, {}, {}
  for i, m in ipairs(moves) do
    mon.moves[i], mon.pp[i], mon.maxPp[i] = m, E.Pokemon.movePp(m), E.Pokemon.movePp(m)
  end
  return mon
end

local function checkTeaching(game, place)
  local session, move = E.Runtime.getSession(), E.lessons[101].move
  local no
  for species = 1, 411 do
    if not E.Learn.canLearnTutorMove(species, 101) then no = species break end
  end
  local first, second = learner(session, 1, BUTTERFREE, { 33 }), learner(session, 2, CATERPIE, { 33 })
  local third = learner(session, 3, no, { 33 })
  walkTo(game, place)
  learn(game, 1, true)
  check(E.Pokemon.knowsMove(first, move), "the first tutor teaches Bug Bite")
  learn(game, 2)
  check(E.Pokemon.knowsMove(second, move), "and teaches it again to another")
  learn(game, 3)
  check(not E.Pokemon.knowsMove(third, move), "but not to who can't learn it")
  go(game, place.map, place.x - 2, place.y)
  check(game:saveGame() ~= false, "saved beside the tutor")
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction(again and { action = "continue" } or { action = "new_game", name = "ADV" })
  U.wait(240)
  load(game)
  local ok, err = pcall(function()
    if again then
      local place = places()[1]
      for _ = 1, 12 do U.tap(game, "b") U.wait(20) end  -- FireRed and LeafGreen tell the story so far
      check(E.Objects._mapId == place.map and tutorHere(place), "the tutor is there after continuing")
      shot(game, "continued")
      walkTo(game, place)
      U.tap(game, "a")
      U.wait(260)
      U.tap(game, "a")
      U.wait(60)
      check(E.Choice.active, "and does not introduce themselves again")
      return
    end
    checkTeaching(game, checkPlaces(game)[1])
  end)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
