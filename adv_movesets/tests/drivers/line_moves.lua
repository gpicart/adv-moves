-- Driver: the line's moves (src/LineMoves.lua) in a real Gen 3 game
-- (tools/driver.sh).
-- Two runs, a fresh process each, MOVESETS on ADVANCE and on ORIGINAL (the
-- first leaves it so, the second puts it back):
--   for p in 1 2; do ADV_PHASE=$p VERSION=emerald tools/driver.sh adv_movesets/tests/drivers/line_moves.lua; done
-- A Ninetales learns a move only Vulpix has by a level won in battle, by a
-- Rare Candy given with the buttons and at the Day Care, and the game's
-- relearner offers it; for every species, wild and trainer Pokemon keep
-- the moves of their own list.  Prints PASS/FAIL lines and how many moves
-- the rule adds.
local U = require("tests.drivers.util")

local VULPIX, NINETALES, TACKLE, RARE_CANDY = 37, 38, 33, 68
local phase = os.getenv("ADV_PHASE") or "1"
local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR")
local fails, checks = 0, 0
local E = {}

local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. " phase " .. phase .. ": " .. msg)
  return cond
end

local function shot(game, name)
  if dir then U.still(game, ("%s/%s_%s%s.png"):format(dir, version, name, phase)) end
end

local function boot(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  E.Pokemon = require("src.core.game3.pokemon")
  E.exports = game.mods.exports.adv_movesets
  E.session = require("src.core.game3.runtime").getSession()
end

local function levelOf(row) return row[1] or row.level end
local function moveOf(row) return tonumber(row[2] or row.move) end

local function find(list, move)
  for _, row in ipairs(list) do if moveOf(row) == move then return levelOf(row) end end
end

-- MOVESETS for the next run.
local function setMovesets(game, value)
  local options = game.options
  options.modOptions = options.modOptions or {}
  options.modOptions.adv_movesets = options.modOptions.adv_movesets or {}
  options.modOptions.adv_movesets.movesets = value
  game:writeOptions()
end

-- The first of Vulpix's moves past level 5 that Ninetales has no row for.
local function inherited()
  local own = E.Pokemon.learnset(NINETALES)
  for _, row in ipairs(E.Pokemon.learnset(VULPIX)) do
    if levelOf(row) > 5 and not find(own, moveOf(row)) then return moveOf(row), levelOf(row) end
  end
end

-- The party's only Pokemon: a Ninetales at `level` that knows Tackle.
local function ninetales(level)
  local Party = require("src.core.game3.party")
  E.session.party = E.session.party or {}
  for i = #E.session.party, 1, -1 do E.session.party[i] = nil end
  Party.giveMon(E.session, NINETALES, level)
  local mon = E.session.party[1]
  mon.moves, mon.pp, mon.maxPp = { TACKLE }, { 35 }, { 35 }
  return mon
end

-- Every species: the lists wild Pokemon and trainers are built from.
local function testLists()
  local P, wrong, gained, species = E.Pokemon, 0, 0, 0
  for sp = 1, 411 do
    local own, full = P.learnset(sp), E.exports.lineMoves(sp)
    local extra = 0
    for _, row in ipairs(full) do if not find(own, moveOf(row)) then extra = extra + 1 end end
    if extra > 0 then species, gained = species + 1, gained + extra end
    for _, level in ipairs({ 20, 40, 65 }) do
      for _, move in ipairs((P.movesAtLevel(sp, level))) do
        if not find(own, move) then wrong = wrong + 1 end
      end
    end
  end
  check(wrong == 0, "wild and trainer Pokemon only know their own list's moves")
  check(species > 0, ("%d species gain %d moves"):format(species, gained))
end

-- With MOVESETS on ADVANCE, no level a species can reach teaches the player's
-- Pokemon two moves.
local function testOneALevel()
  local P, LineMoves = E.Pokemon, require("mods.adv_movesets.src.LineMoves")
  local parents, twice = LineMoves.parents(P._evolutions), {}
  for sp = 1, 411 do
    for level = math.max(2, LineMoves.floor(P._evolutions, parents, sp)), 100 do
      if #P.movesLearnedAt(sp, level) > 1 then twice[#twice + 1] = P.name(sp) .. " " .. level end
    end
  end
  check((#twice == 0) == (phase == "1"), ("%d levels teach two moves %s"):format(#twice, twice[1] or ""))
end

local function testDayCare(move, level)
  local mon = ninetales(level - 1)
  local growth = tonumber(mon.growthRate) or 0
  local need = require("src.core.game3.summary_data").expForLevel(growth, level) - mon.exp
  require("src.core.game3.daycare").applyExperience(mon, need)
  check(mon.level == level and E.Pokemon.knowsMove(mon, move), "the Day Care's level teaches it")
end

local function testRareCandy(game, move, level)
  local PartyMenu, Bag = require("src.ui.game3.party_menu"), require("src.core.game3.bag")
  local mon = ninetales(level - 1)
  Bag.add(E.session.bag, RARE_CANDY, 1)
  PartyMenu.show(E.session.party, { session = E.session, bag = E.session.bag, mode = "use", item = RARE_CANDY })
  U.wait(60)
  for i = 1, 12 do
    if not PartyMenu.open then break end
    U.tap(game, "a"); U.wait(40)
    if E.Pokemon.knowsMove(mon, move) and not E.shown then E.shown = true; shot(game, "line_candy" .. i) end
  end
  if PartyMenu.open then PartyMenu.close() end
  U.wait(30)
  check(mon.level == level and E.Pokemon.knowsMove(mon, move), "a Rare Candy teaches it")
end

local function testRelearner(game, move, level)
  local MoveLearn = require("src.core.game3.move_learn")
  local function offers(mon)
    for _, m in ipairs(MoveLearn.relearnableMoves(mon)) do if m == move then return true end end
    return false
  end
  check(not offers(ninetales(level - 1)), "not remembered a level too early")
  local mon = ninetales(60)
  check(offers(mon), "the relearner offers it")
  local screen = ({ emerald = "rse.", ruby = "rs.", sapphire = "rs." })[version] or ""
  require("src.ui.game3." .. screen .. "move_relearner").show(mon, { session = E.session })
  -- Ruby and Sapphire dress Emerald's, which holds the list.
  local Relearner = require("src.ui.game3." .. (screen ~= "" and "rse." or "") .. "move_relearner")
  U.wait(60)
  shot(game, "line_relearner")
  check(#Relearner.moves() == MoveLearn.countRelearnableMoves(mon), "its screen lists them all")
  for i, m in ipairs(Relearner.moves()) do
    if m == move then Relearner.cursor = i; Relearner.scroll = math.max(0, i - 3) end
  end
  for _ = 1, 10 do
    if E.Pokemon.knowsMove(mon, move) then break end
    U.tap(game, "a"); U.wait(40)
  end
  check(E.Pokemon.knowsMove(mon, move), "and teaches it")
  for _ = 1, 10 do
    if not Relearner.open then break end
    U.tap(game, "a"); U.wait(40)
  end
end

-- The next command of the battle: its first move.
local function attack(Battle)
  if Battle._phase ~= "command" then return end
  local Commands, Ui = require("src.core.game3.battle.commands"), require("src.core.game3.battle.ui")
  Ui._pendingCommand = Commands.playerAction(Battle.getState(), 1, 1)
end

local function testBattle(game, move, level)
  local Battle, Bridge = require("src.core.game3.battle"), require("src.core.game3.battle_bridge")
  local Summary = require("src.core.game3.summary_data")
  local mon = ninetales(level - 1)
  mon.exp = Summary.expForLevel(tonumber(mon.growthRate) or 0, level) - 1
  local foe = { species = 129, level = 5 }  -- a Magikarp
  assert(Bridge.start(nil, game, { party = { foe }, species = 129, level = 5 },
    { headless = true, autoFight = false, fade = false, wild = true }))
  for _ = 1, 4000 do
    if not Battle.isActive() then break end
    attack(Battle)
    Battle.update(0, nil)
  end
  mon = E.session.party[1]
  check(mon.level == level and E.Pokemon.knowsMove(mon, move), "a level won in battle teaches it")
end

return function(game)
  boot(game)
  local ok, err = pcall(function()
    if not check(E.exports.movesets() == (phase == "1"), "MOVESETS as this run wants it") then return end
    testLists()
    testOneALevel()
    local move, level = inherited()
    if not check(move ~= nil, "Vulpix has a move Ninetales lacks") then return end
    print(("ADV %s: %s at %d"):format(version, E.Pokemon.moveName(move), level))
    testDayCare(move, level)
    testRareCandy(game, move, level)
    testRelearner(game, move, level)
    testBattle(game, move, level)
  end)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  setMovesets(game, phase == "1" and "original" or "advance")
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
