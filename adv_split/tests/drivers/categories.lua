-- Driver: the move table against the real game (tools/driver.sh).
--   VERSION=emerald|firered|leafgreen tools/driver.sh adv_split/tests/drivers/categories.lua
-- Every listed move exists, has power and the type the table says; the
-- mod's export answers the table's category.  Prints PASS/FAIL lines and
-- quits with the count.
return function(game)
  local Moves = require("src.core.game3.battle.moves")
  local Types = require("src.core.game3.battle.types")
  local version = os.getenv("ADV_DRIVER_VERSION") or "?"
  local fails, checks = 0, 0
  local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print((cond and "PASS " or "FAIL ") .. msg)
  end

  local mods = game and game.mods
  local exports = mods and mods.exports and mods.exports.adv_split
  check(exports ~= nil, version .. ": adv_split loaded, exports reachable")
  local Categories = exports and exports.Categories
    or require("mods.adv_split.src.Categories")

  for num = 1, Categories.COUNT do
    local ok, def = pcall(Moves.get, num)
    if not (ok and def) then
      check(false, "move " .. num .. " exists")
    else
      local entry = Categories.DIFFERENT[num]
      if entry then
        check((def.power or 0) > 0, num .. " " .. def.id .. " deals damage")
        check(def.type == Categories.TYPE_ID[entry[2]],
          num .. " " .. def.id .. " is " .. entry[2] .. " (game: " .. tostring(Types.name(def.type)) .. ")")
      end
      if exports then
        local want = Categories.of(num, def.power, def.type)
        check(exports.category(num) == want, num .. " " .. def.id .. " export says " .. tostring(want))
      end
    end
  end
  check(not pcall(Moves.get, Categories.COUNT + 1) or Categories.COUNT == 354, "354 moves")
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
