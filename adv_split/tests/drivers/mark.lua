-- Driver: the category mark in a real Gen 3 battle's move box
-- (tools/driver.sh).
--   VERSION=emerald|firered|leafgreen tools/driver.sh adv_split/tests/drivers/mark.lua
-- A new game, a wild battle, the move list opened with the buttons; each
-- move under the cursor draws its mark (once per drawn frame) in place of "TYPE/",
-- with the type's name where the game puts it.  Screenshots go to
-- POKEPORT_SHOT_DIR (<version>_mark<slot>.png; mark5 = Crunch with SPLIT off,
-- mark6 = CATEGORY MARK off).
-- Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

return function(game)
  local version = os.getenv("ADV_DRIVER_VERSION") or "?"
  local dir = os.getenv("POKEPORT_SHOT_DIR")
  local fails, checks = 0, 0
  local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
    return cond
  end
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)

  local ok, err = pcall(function()
    local Runtime = require("src.core.game3.runtime")
    local Party = require("src.core.game3.party")
    local BattleBridge = require("src.core.game3.battle_bridge")
    local Battle = require("src.core.game3.battle")
    local Ui = require("src.core.game3.battle.ui")
    local C = require("src.core.game3.constants").of(version)
    local exports = game.mods and game.mods.exports and game.mods.exports.adv_split
    if not check(exports ~= nil and exports.Mark ~= nil, "adv_split loaded with its mark") then return end

    -- Count the marks drawn and keep the last one's category and place.
    local Mark = exports.Mark
    local drawn, last = 0, nil
    local draw = Mark.draw
    Mark.draw = function(G, cat, x, y)
      drawn = drawn + 1
      last = { cat = cat, x = x, y = y }
      return draw(G, cat, x, y)
    end

    local session = Runtime.getSession()
    local function sp(n) return C.species.byName["SPECIES_" .. n] end
    local function mv(n) return C.moves.byName["MOVE_" .. n] end
    session.party = {}
    Party.giveMon(session, sp("GENGAR"), 50, "GENGAR")
    local m = session.party[1]
    m.moves = { mv("SHADOW_BALL"), mv("CRUNCH"), mv("THUNDERBOLT"), mv("HYPNOSIS") }
    m.pp = { 15, 15, 15, 20 }; m.maxPp = { 15, 15, 15, 20 }
    check(BattleBridge.startWild(Runtime._mod, game, { species = sp("ZIGZAGOON"), level = 3 }, {}),
      "wild battle started")
    local f, lastTap = 0, 0
    for _ = 1, 6000 do
      if Battle.isActive() and Battle._phase == "command" and Ui._mode == "menu" then break end
      f = f + 1
      if Ui.dialogPending and Ui.dialogPending() and f - lastTap >= 14 then
        lastTap = f; U.tap(game, "a")
      else
        U.wait(1)
      end
    end
    drawn = 0
    U.wait(20)
    check(drawn == 0, "no mark on the action menu")

    U.tap(game, "a"); U.wait(30)
    check(Ui._mode == "moves", "move list open")
    local function look(slot, want, label)
      drawn, last = 0, nil
      U.wait(10)
      check(drawn >= 1 and last and last.cat == want,
        ("%s: %s mark (%d draws)"):format(label, want, drawn))
      if dir then U.still(game, ("%s/%s_mark%d.png"):format(dir, version, slot)) end
      return last
    end
    local a = look(1, "special", "Shadow Ball")
    U.tap(game, "right"); look(2, "physical", "Crunch")
    U.tap(game, "down"); look(4, "status", "Hypnosis")
    U.tap(game, "left"); local c = look(3, "special", "Thunderbolt")
    check(a and c and a.x == c.x and a.y == c.y, "the mark stays in one place")

    game.mods.modOptions = game.mods.modOptions or {}
    game.mods.modOptions.adv_split = game.mods.modOptions.adv_split or {}
    game.mods.modOptions.adv_split.split = false
    U.tap(game, "up"); U.tap(game, "right"); look(5, "special", "SPLIT off: Crunch by its type")
    game.mods.modOptions.adv_split.split = true

    game.mods.modOptions.adv_split.mark = false
    drawn = 0
    U.wait(5)
    if dir then U.still(game, ("%s/%s_mark6.png"):format(dir, version)) end
    check(drawn == 0, "CATEGORY MARK off: the box is the game's own")
    game.mods.modOptions.adv_split.mark = true
  end)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
