-- Driver: REUSABLE TMS, REUSABLE TUTORS and RELEARN in a real Gen 3 game
-- (tools/driver.sh).
--   VERSION=emerald|firered|leafgreen tools/driver.sh adv_learn/tests/drivers/teaching.lua
-- A TM taught from the party menu with the buttons and through the item
-- code stays in the bag, and tossing one still takes it; every tutor flag
-- of the game reads unset while its value stays in the save; the party
-- menu's RELEARN row opens the game's relearner, teaches, and is left with no
-- question; B in a tutor's lesson chooses a Pokemon again.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local TM_ROAR, HM_CUT = 293, 339

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR")
local fails, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
  return cond
end

local function setMoves(mon, moves)
  local Pokemon = require("src.core.game3.pokemon")
  mon.moves, mon.pp, mon.maxPp = {}, {}, {}
  for i, m in ipairs(moves) do
    mon.moves[i], mon.pp[i], mon.maxPp[i] = m, Pokemon.movePp(m), Pokemon.movePp(m)
  end
end

local function knows(mon, move)
  return require("src.core.game3.pokemon").knowsMove(mon, move)
end

local function testTms(session)
  local Bag = require("src.core.game3.bag")
  local ItemUse = require("src.core.game3.item_use")
  local bag, mon = session.bag, session.party[1]
  Bag.add(bag, TM_ROAR, 1)
  Bag.add(bag, HM_CUT, 1)
  setMoves(mon, { 10 })
  check(ItemUse.useTm(session, bag, TM_ROAR, 1) and knows(mon, 46), "TM05 teaches Roar")
  check(Bag.has(bag, TM_ROAR, 1), "TM05 stays in the bag")
  check(ItemUse.useTm(session, bag, HM_CUT, 1) and knows(mon, 15), "HM01 teaches Cut")
  check(Bag.has(bag, HM_CUT, 1), "HM01 stays, as always")
  Bag.remove(bag, TM_ROAR, 1)
  check(not Bag.has(bag, TM_ROAR, 1), "tossing the TM takes it")
end

local function testTmScreen(game, session)
  local Bag = require("src.core.game3.bag")
  local PartyMenu = require("src.ui.game3.party_menu")
  local bag, mon = session.bag, session.party[1]
  Bag.add(bag, TM_ROAR, 1)
  setMoves(mon, { 10 })
  PartyMenu.show(session.party, { session = session, bag = bag, mode = "use", item = TM_ROAR })
  U.wait(60)
  for _ = 1, 8 do
    if not PartyMenu.open then break end
    U.tap(game, "a"); U.wait(40)
  end
  check(knows(mon, 46), "party menu: TM05 teaches Roar")
  check(Bag.has(bag, TM_ROAR, 1), "party menu: TM05 stays in the bag")
  if PartyMenu.open then PartyMenu.close() end
  U.wait(30)
end

local function testTutors()
  local Flags = require("src.core.game3.scripting.flags")
  local Teaching = require("mods.adv_learn.src.Teaching")
  local C = require("src.core.game3.constants").of(version)
  local store = require("src.core.game3.scripting.space").getStore()
  local n, unread, kept = 0, true, true
  for id in pairs(Teaching.tutorFlags(C.flags.byName)) do
    n = n + 1
    Flags.setFlag(store, nil, id, true)
    if Flags.getFlag(store, nil, id) then unread = false end
    if store.flags[id] ~= true then kept = false end
  end
  -- Ruby and Sapphire have no tutor that teaches once.
  local want = ({ emerald = 10, firered = 19, leafgreen = 19 })[version] or 0
  check(n == want, ("%d tutor flags (%d)"):format(want, n))
  check(unread, "a tutor that taught offers again")
  check(kept, "the save keeps the tutors' flags")
  Flags.setFlag(store, nil, 0x820, true)
  check(Flags.getFlag(store, nil, 0x820), "other flags read as they are")
  Flags.setFlag(store, nil, 0x820, false)
end

local function relearnRow(PartyMenu)
  for i, row in ipairs(PartyMenu.ACTIONS) do
    if type(row) == "table" and row.label == "RELEARN" then return i end
  end
end

local function shot(game, name)
  if dir then U.still(game, ("%s/%s_%s.png"):format(dir, version, name)) end
end

local function testRelearn(game, session)
  local PartyMenu = require("src.ui.game3.party_menu")
  local Stack = require("src.ui.game3.stack")
  local MoveLearn = require("src.core.game3.move_learn")
  local mon = session.party[1]
  setMoves(mon, { 15 })
  local first = MoveLearn.relearnableMoves(mon)[1]
  PartyMenu.show(session.party, { session = session })
  U.wait(60)
  U.tap(game, "a"); U.wait(20)
  local row = relearnRow(PartyMenu)
  if not check(row == #PartyMenu.ACTIONS - 1, "RELEARN sits before CANCEL") then return end
  PartyMenu.actionCursor = row
  shot(game, "relearn_row")
  U.tap(game, "a"); U.wait(60)
  shot(game, "relearn_list")
  for _ = 1, 12 do
    if knows(mon, first) then break end
    U.tap(game, "a"); U.wait(40)
  end
  check(knows(mon, first), "the relearner teaches the first move of its list")
  for _ = 1, 8 do
    if not Stack.has("move_relearner") then break end
    U.tap(game, "a"); U.wait(40)
  end
  U.wait(60)
  check(PartyMenu.open and PartyMenu.mode == "list", "back on the party menu")
  shot(game, "relearn_back")
  PartyMenu.close()
end

-- RELEARN, then B (or CANCEL, the row after the last move): the party menu.
local function testLeave(game, session, button)
  local PartyMenu = require("src.ui.game3.party_menu")
  local Stack = require("src.ui.game3.stack")
  local mon = session.party[1]
  setMoves(mon, { 15 })
  PartyMenu.show(session.party, { session = session })
  U.wait(60)
  U.tap(game, "a"); U.wait(20)
  PartyMenu.actionCursor = relearnRow(PartyMenu)
  U.tap(game, "a"); U.wait(60)
  check(Stack.has("move_relearner"), button .. ": the relearner is open")
  if button == "CANCEL" then
    local screen = require(version:find("^[fl]") and "src.ui.game3.move_relearner" or "src.ui.game3.rse.move_relearner")
    for _ = 1, #screen.moves() do U.tap(game, "down"); U.wait(4) end
    -- A Tale Across the Sea's list has no CANCEL row.
    if screen.cursor <= #screen.moves() then return screen.finish(false), PartyMenu.close() end
  end
  U.tap(game, button == "B" and "b" or "a"); U.wait(40)
  check(not Stack.has("move_relearner"), button .. " leaves without a question")
  check(PartyMenu.open and PartyMenu.mode == "list", button .. ": back on the party menu")
  shot(game, "relearn_left_" .. button)
  PartyMenu.close()
end

-- A person's relearner, opened without the row, asks as in the game.
local function testPerson(game, session)
  local Stack = require("src.ui.game3.stack")
  local Teaching = require("mods.adv_learn.src.Teaching")
  local mon = session.party[1]
  setMoves(mon, { 15 })
  local base = require(Teaching.BASE[version] or Teaching.SCREEN[version])
  require(Teaching.SCREEN[version]).show(mon, { session = session })
  U.wait(60)
  U.tap(game, "b"); U.wait(40)
  check(Stack.has("move_relearner") and base.state == "yesno", "a person's relearner still asks")
  U.tap(game, "a"); U.wait(40)
  check(not Stack.has("move_relearner"), "and YES leaves it")
end

-- Presses A until the summary asks which move to forget.
local function toForgetList(game)
  local Stack = require("src.ui.game3.stack")
  for _ = 1, 20 do
    if Stack.has("summary") then break end
    U.tap(game, "a"); U.wait(40)
  end
  U.wait(30)
  return Stack.has("summary")
end

-- A new tutor's lesson to who has four moves: B, and then the lesson.
local function testTutorBack(game, session)
  local PartyMenu, tutors = require("src.ui.game3.party_menu"), game.mods.exports.adv_movesets
  if not (tutors and tutors.tutorMoves) then return end
  local mon, move = session.party[2], tutors.tutorMoves[101].move
  mon.species = 12  -- Butterfree learns Bug Bite
  setMoves(mon, { 10, 33, 45, 39 })
  PartyMenu.show(session.party, nil, { mode = "move_tutor", tutor = 101, session = session })
  U.wait(60)
  U.tap(game, "down"); U.wait(20)
  check(toForgetList(game), "tutor: which move to forget")
  shot(game, "tutor_forget")
  U.tap(game, "b"); U.wait(60)
  shot(game, "tutor_back")
  check(PartyMenu.open and PartyMenu.mode == "move_tutor" and PartyMenu.cursor == 2 and not knows(mon, move),
    "tutor: B goes back to choosing a Pokemon")
  toForgetList(game)
  for _ = 1, 12 do
    if not PartyMenu.open then break end
    U.tap(game, "a"); U.wait(40)
  end
  check(knows(mon, move) and not PartyMenu.open and PartyMenu._tutorResult, "tutor: and then the lesson is taught")
end

-- Four field moves: RELEARN is the ninth row, the last that fits.
local function testFullMenu(game, session)
  local PartyMenu = require("src.ui.game3.party_menu")
  setMoves(session.party[1], { 15, 19, 70, 249 })
  PartyMenu.show(session.party, { session = session })
  U.wait(60)
  U.tap(game, "a"); U.wait(20)
  shot(game, "relearn_full")
  check(#PartyMenu.ACTIONS == 9 and relearnRow(PartyMenu) == 8, "RELEARN fits under four field moves")
  PartyMenu.close()
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  local ok, err = pcall(function()
    local session = require("src.core.game3.runtime").getSession()
    local C = require("src.core.game3.constants").of(version)
    session.party = {}
    local Party = require("src.core.game3.party")
    Party.giveMon(session, C.species.byName.SPECIES_CHARIZARD, 50, "CHARIZARD")
    Party.giveMon(session, C.species.byName.SPECIES_GARDEVOIR, 40, "GARDEVOIR")
    testTms(session)
    testTmScreen(game, session)
    testTutors()
    testRelearn(game, session)
    testLeave(game, session, "B")
    testLeave(game, session, "CANCEL")
    testPerson(game, session)
    testFullMenu(game, session)
    testTutorBack(game, session)
  end)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
