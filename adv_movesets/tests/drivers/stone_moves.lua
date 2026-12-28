-- Driver: the strong moves kept for later (src/StoneMoves.lua) in a real
-- Gen 3 game (tools/driver.sh), with MOVESETS on ADVANCE (the default):
--   VERSION=emerald tools/driver.sh adv_movesets/tests/drivers/stone_moves.lua
-- Prints every move that waits and its level, checks Arcanine's and
-- Ninetales' at the levels around, that a move known stays, that a
-- wild Arcanine is the same, and takes a picture of the
-- relearner for an Arcanine of level 25 and of 40.
local U = require("tests.drivers.util")

local NINETALES, ARCANINE = 38, 59
local FLAMETHROWER, CRUNCH, EXTREMESPEED, TACKLE = 53, 242, 245, 33
local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local fails, E = 0, {}

local function check(cond, msg)
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end

local function boot(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  E.Pokemon, E.MoveLearn = require("src.core.game3.pokemon"), require("src.core.game3.move_learn")
  E.session = require("src.core.game3.runtime").getSession()
end

-- The party's only Pokemon, that knows Tackle.
local function give(species, level)
  E.session.party = E.session.party or {}
  for i = #E.session.party, 1, -1 do E.session.party[i] = nil end
  require("src.core.game3.party").giveMon(E.session, species, level)
  local mon = E.session.party[1]
  mon.moves, mon.pp, mon.maxPp = { TACKLE }, { 35 }, { 35 }
  return mon
end

local function has(list, move)
  for _, m in ipairs(list) do if m == move then return true end end
  return false
end

local function offers(species, level, move)
  return has(E.MoveLearn.relearnableMoves(give(species, level)), move)
end

-- The first level each move of a species' own list is offered at, against
-- its list's: the ones that differ, by name.
local function waiting(species)
  local P, out = E.Pokemon, {}
  local mon = { species = species, moves = {} }
  for _, row in ipairs(P.learnset(species)) do
    local own, move = tonumber(row[1] or row.level), tonumber(row[2] or row.move)
    for level = own, 100 do
      mon.level = level
      if has(E.MoveLearn.relearnableMoves(mon), move) then
        if level > own then out[#out + 1] = ("%s %d"):format(P.moveName(move), level) end
        break
      end
    end
  end
  return out
end

local function report()
  local species, moves = 0, 0
  for sp = 1, 411 do
    local list = waiting(sp)
    if #list > 0 then
      species, moves = species + 1, moves + #list
      print("WAIT " .. E.Pokemon.name(sp) .. ": " .. table.concat(list, ", "))
    end
  end
  check(species > 0, ("%d species keep %d moves"):format(species, moves))
end

local function picture(game, level)
  local dir = os.getenv("POKEPORT_SHOT_DIR")
  local folder = ({ emerald = "rse.", ruby = "rs.", sapphire = "rs." })[version] or ""
  local base = require("src.ui.game3." .. (folder ~= "" and "rse." or "") .. "move_relearner")
  require("src.ui.game3." .. folder .. "move_relearner").show(give(ARCANINE, level), { session = E.session })
  U.wait(60)
  check(has(base.moves(), FLAMETHROWER) == (level >= 40), "the relearner's screen at " .. level)
  if dir then U.still(game, ("%s/%s_stone_%d.png"):format(dir, version, level)) end
  base.finish(false)
  U.wait(60)
end

local function testLevels()
  check(not offers(ARCANINE, 39, FLAMETHROWER) and offers(ARCANINE, 40, FLAMETHROWER), "Arcanine, Flamethrower at 40")
  check(not offers(ARCANINE, 34, CRUNCH) and offers(ARCANINE, 35, CRUNCH), "Crunch at 35")
  check(not offers(ARCANINE, 34, EXTREMESPEED) and offers(ARCANINE, 35, EXTREMESPEED), "Extremespeed at 35")
  check(not offers(NINETALES, 28, FLAMETHROWER) and offers(NINETALES, 29, FLAMETHROWER),
    "Ninetales, Flamethrower with Vulpix, at 29")
end

local function testKept()
  local mon = give(ARCANINE, 25)
  mon.moves[1] = FLAMETHROWER
  E.MoveLearn.relearnableMoves(mon)
  check(E.Pokemon.knowsMove(mon, FLAMETHROWER), "a move it knows stays")
  check(has((E.Pokemon.movesAtLevel(ARCANINE, 25)), FLAMETHROWER), "a wild Arcanine still knows it")
end

return function(game)
  boot(game)
  local ok, err = pcall(function()
    report()
    testLevels()
    testKept()
    picture(game, 25)
    picture(game, 40)
  end)
  check(ok, "no error " .. tostring(err or ""))
  print(("%s: %d failures"):format(version, fails))
  love.event.quit(fails == 0 and 0 or 1)
end
