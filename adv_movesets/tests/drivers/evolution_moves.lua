-- Driver: the moves of an evolution (src/PlayerMoves.lua) in a real Gen 3
-- game (tools/driver.sh), MOVESETS on ADVANCE:
--   VERSION=emerald tools/driver.sh adv_movesets/tests/drivers/evolution_moves.lua
-- With the buttons, in the party menu and the evolution's own scene: an Abra
-- evolves by a Rare Candy at 16 and another at 30, a Growlithe by a Fire
-- Stone, a Scyther by a trade's scene, a Pokemon with four moves is asked
-- which to forget, and the Kadabra learns Psybeam at 21.  In a battle a
-- level evolves an Abra.  Every species' move is offered on evolving.
-- Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local ABRA, KADABRA, GROWLITHE, ARCANINE, SCYTHER, SCIZOR = 63, 64, 58, 59, 123, 212
local CONFUSION, PSYBEAM, EXTREMESPEED = 93, 60, 245
local RARE_CANDY, FIRE_STONE = 68, 95
local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR")
local fails, checks = 0, 0
local E = {}

local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
  return cond
end

local function shot(game, name)
  if dir then U.still(game, ("%s/%s_evo_%s.png"):format(dir, version, name)) end
end

local function boot(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  E.Pokemon = require("src.core.game3.pokemon")
  E.Scene = require("src.ui.game3.evolution_scene")
  E.LearnMove = require("src.core.game3.battle.learn_move")
  E.exports = game.mods.exports.adv_movesets
  E.session = require("src.core.game3.runtime").getSession()
end

-- The party's only Pokemon, with these moves.
local function only(species, level, moves)
  E.session.party = E.session.party or {}
  for i = #E.session.party, 1, -1 do E.session.party[i] = nil end
  require("src.core.game3.party").giveMon(E.session, species, level)
  local mon = E.session.party[1]
  mon.moves, mon.pp, mon.maxPp = moves, {}, {}
  for i = 1, #moves do mon.pp[i], mon.maxPp[i] = 10, 10 end
  return mon
end

-- Presses A through whatever is open until done() or the time is over.
local function through(game, done, name)
  for _ = 1, 150 do
    if done() then return end
    if name and E.LearnMove._active and not E["shot" .. name] then
      E["shot" .. name] = true
      U.wait(60)
      shot(game, name)
    end
    U.tap(game, "a"); U.wait(20)
  end
end

local function settle(game)
  through(game, function() return not E.Scene.open and not E.LearnMove.busy() end)
  local PartyMenu = require("src.ui.game3.party_menu")
  if PartyMenu.open then PartyMenu.close() end
  U.wait(30)
end

local function useItem(game, mon, item, move, name)
  local PartyMenu, Bag = require("src.ui.game3.party_menu"), require("src.core.game3.bag")
  Bag.add(E.session.bag, item, 1)
  PartyMenu.show(E.session.party, { session = E.session, bag = E.session.bag, mode = "use", item = item })
  U.wait(60)
  through(game, function() return E.Pokemon.knowsMove(mon, move) end, name)
  settle(game)
end

local function testCandy(game)
  local mon = only(ABRA, 15, { 100, 148, 104, 50 })
  useItem(game, mon, RARE_CANDY, CONFUSION, "kadabra")
  check(mon.species == KADABRA and mon.level == 16, "the Abra evolved at 16")
  check(E.Pokemon.knowsMove(mon, CONFUSION), "and learned Confusion")
  mon = only(ABRA, 29, { 100 })
  useItem(game, mon, RARE_CANDY, CONFUSION)
  check(mon.species == KADABRA and mon.level == 30 and E.Pokemon.knowsMove(mon, CONFUSION), "at 30 too")
  mon = only(KADABRA, 20, { CONFUSION })
  useItem(game, mon, RARE_CANDY, PSYBEAM)
  check(mon.level == 21 and E.Pokemon.knowsMove(mon, PSYBEAM), "a Kadabra learns Psybeam at 21")
end

local function testStone(game)
  local mon = only(GROWLITHE, 20, { 44, 46, 52, 43 })
  useItem(game, mon, FIRE_STONE, EXTREMESPEED, "arcanine")
  check(mon.species == ARCANINE, "the Fire Stone evolved the Growlithe")
  check(E.Pokemon.knowsMove(mon, EXTREMESPEED), "which forgot a move for Extremespeed")
end

-- Pikachu's Thunderbolt, for a Raichu that evolved without it.
local function testLater()
  local level
  for _, row in ipairs(E.Pokemon.learnset(25)) do
    if tonumber(row[2] or row.move) == 85 then level = row[1] or row.level end
  end
  local found = false
  for _, move in ipairs(E.Pokemon.movesLearnedAt(26, level)) do found = found or move == 85 end
  check(level > 20 and found, "a Raichu learns Thunderbolt at Pikachu's level, " .. tostring(level))
end

local function testTrade(game)
  local mon = only(SCYTHER, 25, { 98 })
  local move = E.Pokemon.moveIdFromName and E.Pokemon.moveIdFromName("BULLET_PUNCH")
    or require("src.core.game3.battle.moves").numForName("BULLET_PUNCH")
  E.Scene.start(mon, SCIZOR, { canStop = false, session = E.session, via = "trade" })
  through(game, function() return E.Pokemon.knowsMove(mon, move) end)
  settle(game)
  check(mon.species == SCIZOR and E.Pokemon.knowsMove(mon, move), "a trade's scene offers Scizor's Bullet Punch")
end

-- A level won in a battle on the screen (a headless one teaches nothing on
-- evolving), and the evolution after it.
local function testBattle(game)
  local Battle, Bridge = require("src.core.game3.battle"), require("src.core.game3.battle_bridge")
  local mon = only(ABRA, 15, { 33 })
  mon.exp = require("src.core.game3.summary_data").expForLevel(tonumber(mon.growthRate) or 0, 16) - 1
  assert(Bridge.start(nil, game, { party = { { species = 129, level = 2 } }, species = 129, level = 2 },
    { fade = false, wild = true }))
  through(game, function() return not Battle.isActive() end)
  settle(game)
  mon = E.session.party[1]
  check(mon.species == KADABRA and E.Pokemon.knowsMove(mon, CONFUSION), "evolved after a battle, it knows Confusion")
end

-- Every species' offer, at a level its list says nothing of.
local function testAll()
  local Evolution, evolving, wrong = require("src.core.game3.evolution"), 0, 0
  for species = 1, 411 do
    local moves = E.exports.evolutionMoves(species)
    if #moves > 0 then
      evolving = evolving + 1
      local mon = only(ABRA, 99, { 1 })
      Evolution.apply(mon, species, nil)
      local offer = E.LearnMove.movesForLevels(mon, { 99 })
      if #offer ~= #moves then wrong = wrong + 1 end
      if #E.LearnMove.movesForLevels(mon, { 99 }) ~= 0 then wrong = wrong + 1 end
    end
  end
  check(evolving > 80 and wrong == 0, ("%d species are offered theirs, once"):format(evolving))
end

return function(game)
  boot(game)
  local ok, err = pcall(function()
    testCandy(game)
    testStone(game)
    testLater()
    testTrade(game)
    testBattle(game)
    testAll()
  end)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
