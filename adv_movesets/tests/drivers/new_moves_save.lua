-- Driver: a save with new moves, and the way back (tools/driver.sh).
--   for p in 1 2 3; do ADV_PHASE=$p VERSION=emerald tools/driver.sh adv_movesets/tests/drivers/new_moves_save.lua; done
-- 1: a party, a boxed and a Day-Care Pokemon with new moves; the summary
--    shows them (pictures in SHOT_DIR); saved.
-- 2: continued: the moves are still there; NEW MOVES is turned off.
-- 3: continued: each is its Gen 3 stand-in, nobody learns new moves; the
--    option goes back on.
-- It writes the save and options of DRIVER_IDENTITY.
local U = require("tests.drivers.util")
local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local phase = os.getenv("ADV_PHASE") or "1"
local PLAY_ROUGH, CLOSE_COMBAT, TAKE_DOWN, SUPERPOWER, TACKLE = 357, 368, 36, 276, 33
local isFrlg = version == "firered" or version == "leafgreen"

local fails, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. " " .. phase .. ": " .. msg)
  return cond
end

local function shot(game, name) U.still(game, ("%s/%s_new_%s.png"):format(dir, version, name)) end

local function setOption(game, on)
  local options = game.options
  options.modOptions = options.modOptions or {}
  options.modOptions.adv_movesets = options.modOptions.adv_movesets or {}
  options.modOptions.adv_movesets.newmoves = on
  game:writeOptions()
end

local function teach(mon, moves)
  local Pokemon = require("src.core.game3.pokemon")
  mon.moves, mon.pp, mon.maxPp = moves, {}, {}
  for i, id in ipairs(moves) do mon.pp[i], mon.maxPp[i] = Pokemon.movePp(id), Pokemon.movePp(id) end
end

local function movesOf(mon)
  local out = {}
  for i = 1, 4 do out[i] = require("src.core.game3.pokemon").moveIdAt(mon, i) end
  return table.concat(out, " ")
end

-- The Pokemon under test: the party's, a box's, the Day-Care's.
local function holders(session)
  local Daycare = require("src.core.game3.daycare")
  local boxed
  for _, mon in pairs(session.storage.boxes[1].mons) do boxed = boxed or mon end
  return { party = session.party[1], box = boxed, dayCare = Daycare.mon(Daycare.stateOf(session), 1) }
end

local function checkScreens(game, session)
  require("src.ui.game3.summary_menu").openMenu(session.party, 1, { session = session })
  U.wait(60)
  for _ = 1, 2 do U.tap(game, "right"); U.wait(40) end
  U.tap(game, "a"); U.wait(30)
  shot(game, "summary")
  if isFrlg then return end
  U.tap(game, "b"); U.wait(20)
  U.tap(game, "right"); U.wait(40)
  U.tap(game, "a"); U.wait(30)
  shot(game, "contest")
end

local function make(game, session)
  local Party, Daycare = require("src.core.game3.party"), require("src.core.game3.daycare")
  local Storage = require("src.core.game3.storage")
  session.party = {}
  Party.giveMon(session, 143, 60)
  Party.giveMon(session, 143, 60)
  Party.giveMon(session, 143, 60)
  for _, mon in ipairs(session.party) do teach(mon, { PLAY_ROUGH, TACKLE, CLOSE_COMBAT }) end
  if Storage.ensure then Storage.ensure(session) end
  session.storage.boxes[1].mons[1] = table.remove(session.party)
  Daycare.setMon(Daycare.stateOf(session), 1, table.remove(session.party))
  game:saveGame()
  check(true, "saved")
  checkScreens(game, session)
end

local function learnsNew()
  local Pokemon = require("src.core.game3.pokemon")
  for sp = 1, 411 do
    for _, row in ipairs(Pokemon.learnset(sp) or {}) do
      if tonumber(row[2] or row.move) > 354 then return true end
    end
  end
  return false
end

local function checkHolders(session, want, what)
  for name, mon in pairs(holders(session)) do
    check(movesOf(mon) == want, name .. " " .. what .. ": " .. movesOf(mon))
  end
end

local PHASES = {
  ["1"] = make,
  ["2"] = function(game, session)
    checkHolders(session, table.concat({ PLAY_ROUGH, TACKLE, CLOSE_COMBAT }, " "), "keeps its new moves")
    check(learnsNew(), "Pokemon learn new moves")
    setOption(game, false)
  end,
  ["3"] = function(game, session)
    checkHolders(session, table.concat({ TAKE_DOWN, TACKLE, SUPERPOWER }, " "), "has Gen 3 moves again")
    check(session.party[1].pp[3] <= 5, "PP of the stand-in")
    check(not learnsNew(), "nobody learns new moves")
    setOption(game, true)
  end,
}

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  if phase == "1" then setOption(game, true) end
  game:_handleBootAction(phase == "1" and { action = "new_game", name = "ADV" } or { action = "continue" })
  U.wait(240)
  local ok, err = pcall(PHASES[phase], game, require("src.core.game3.runtime").getSession())
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
