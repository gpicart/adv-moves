-- Driver: modern move data in a real Gen 3 game (tools/driver.sh).
--   VERSION=emerald|firered|leafgreen tools/driver.sh adv_moves/tests/drivers/movedata.lua
-- With MOVE DATA on MODERN (the default): every row of src/MoveData.lua as
-- the engine's battle (battle/moves.lua) and its data module
-- (pokemon.lua battleMove) read it, and a few moves left alone.  Prints
-- FAIL lines and the count.
local U = require("tests.drivers.util")

return function(game)
  local version = os.getenv("ADV_DRIVER_VERSION") or "?"
  local fails, checks = 0, 0
  local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1; print("FAIL " .. version .. ": " .. msg) end
    return cond
  end
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(200)

  local ok, err = pcall(function()
    local Moves = require("src.core.game3.battle.moves")
    local Pokemon = require("src.core.game3.pokemon")
    local Types = require("src.core.game3.battle.types")
    local exports = game.mods and game.mods.exports and game.mods.exports.adv_moves
    if not check(exports and exports.modernMoves and exports.modernMoves(), "adv_moves loaded, MOVE DATA modern") then
      return
    end
    local TYPE = { GHOST = Types.ID.GHOST }
    local rows = 0
    for n, row in pairs(exports.MoveData.ROWS) do
      rows = rows + 1
      local def, data = Moves.get(n), Pokemon.battleMove(n)
      for _, field in ipairs(exports.MoveData.FIELDS) do
        local change = row[field]
        if change then
          local want = change[2]
          if field == "type" then want = TYPE[want] end
          check(def and tonumber(def[field]) == want,
            ("%s %s: battle reads %s, wants %s"):format(row[1], field, tostring(def and def[field]), tostring(want)))
          check(data and tonumber(data[field]) == want,
            ("%s %s: data reads %s, wants %s"):format(row[1], field, tostring(data and data[field]), tostring(want)))
        end
      end
    end
    check(rows == 84, "84 rows: " .. rows)
    check(tonumber(Moves.get(129).accuracy) == 0, "Swift keeps accuracy 0 (never misses by effect)")
    check(tonumber(Moves.get(18).accuracy) == 100, "Whirlwind keeps Gen 3 accuracy")
    check(tonumber(Moves.get(89).power) == 100, "Earthquake unchanged")
    check(tonumber(Pokemon.movePp(105)) == 5, "Recover's PP is 5 for new PP counts")
  end)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
