-- Driver: the level-up and egg lists keep the new moves each time a save is
-- entered without closing the game (tools/driver.sh).
--   VERSION=emerald tools/driver.sh adv_movesets/tests/drivers/new_moves_reload.lua
-- A battle reads the move table again (Moves.loadRomPack), and entering a
-- save the species tables (Pokemon.install, from Runtime.start).
local U = require("tests.drivers.util")
local version = os.getenv("ADV_DRIVER_VERSION") or "?"

local fails = 0
local function check(cond, msg)
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end

local function count(Pokemon)
  local empty, new = 0, 0
  local function add(move)
    move = tonumber(move) or 0
    if move <= 0 then empty = empty + 1 elseif move >= 355 then new = new + 1 end
  end
  for species = 1, 411 do
    for _, row in ipairs(Pokemon.learnset(species) or {}) do add(row[2] or row.move) end
    for _, move in ipairs(Pokemon.eggMoves(species) or {}) do add(move) end
  end
  return empty, new
end

return function(game)
  local Pokemon = require("src.core.game3.pokemon")
  local Moves = require("src.core.game3.battle.moves")
  while not game.phase do U.wait(1) end
  U.wait(60)
  local _, first = count(Pokemon)
  check(first > 0, "new moves in the lists at the title: " .. first)
  for time = 1, 4 do
    Moves.loadRomPack(Pokemon._cache)
    Pokemon.install(Pokemon._cache)
    local empty, new = count(Pokemon)
    check(empty == 0 and new == first, ("save entered, time %d: %d new, %d empty"):format(time, new, empty))
    local row = Moves.get(357)
    check(row.power == 90 and Pokemon.moveName(357) == "PLAY ROUGH",
      ("Play Rough, time %d: %s, power %s"):format(time, tostring(Pokemon.moveName(357)), tostring(row.power)))
  end
  print(("[driver] %s: %d failed"):format(version, fails))
  love.event.quit(fails == 0 and 0 or 1)
end
