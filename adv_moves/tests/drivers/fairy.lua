-- Driver: the Fairy type in a real Gen 3 game (tools/driver.sh).
--   VERSION=emerald|firered|leafgreen tools/driver.sh adv_moves/tests/drivers/fairy.lua
-- With FAIRY on (the default): the type's name and index, its matchups in
-- the engine's chart (and the Gen 6 Steel change), the species and moves
-- that became Fairy, as the engine's own modules read them.  Then the
-- summary of a Clefairy and a battle's move box with Charm, for the eye
-- (POKEPORT_SHOT_DIR: <version>_fairy_*.png).  Prints PASS/FAIL lines.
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
    local Types = require("src.core.game3.battle.types")
    local Pokemon = require("src.core.game3.pokemon")
    local Moves = require("src.core.game3.battle.moves")
    local C = require("src.core.game3.constants").of(version)
    local exports = game.mods and game.mods.exports and game.mods.exports.adv_moves
    if not check(exports ~= nil and exports.fairy and exports.fairy(), "adv_moves loaded, FAIRY on") then return end

    local T = Types.ID
    local F = 18
    check(Types.name(F) == "FAIRY", "type 18 is FAIRY: " .. tostring(Types.name(F)))
    local function eff(a, d) return Types.effectiveness(a, d) end
    check(eff(F, T.DRAGON) == 2 and eff(F, T.FIGHTING) == 2 and eff(F, T.DARK) == 2,
      "Fairy hits Dragon, Fighting, Dark x2")
    check(eff(F, T.FIRE) == 0.5 and eff(F, T.POISON) == 0.5 and eff(F, T.STEEL) == 0.5,
      "Fairy x0.5 on Fire, Poison, Steel")
    check(eff(T.DRAGON, F) == 0, "Dragon does nothing to Fairy")
    check(eff(T.POISON, F) == 2 and eff(T.STEEL, F) == 2, "Poison and Steel hit Fairy x2")
    check(eff(T.FIGHTING, F) == 0.5 and eff(T.BUG, F) == 0.5 and eff(T.DARK, F) == 0.5,
      "Fighting, Bug, Dark x0.5 on Fairy")
    check(eff(T.GHOST, T.STEEL) == 1 and eff(T.DARK, T.STEEL) == 1, "Gen 6: Ghost and Dark hit Steel neutrally")
    check(eff(T.FIRE, T.GRASS) == 2 and eff(T.NORMAL, T.GHOST) == 0 and eff(T.WATER, T.FIRE) == 2,
      "native matchups kept")
    -- typeCalc reads the flat table: Fairy vs Dragon/Flying and a Dragon move vs Fairy.
    local _, flags = Types.typeCalc(F, T.DRAGON, T.FLYING, 100)
    check(flags and flags.super, "typeCalc: Fairy vs Dragon/Flying is super effective")
    local _, flags2 = Types.typeCalc(T.DRAGON, F, F, 100)
    check(flags2 and flags2.immune, "typeCalc: Dragon vs Fairy has no effect")

    local function sp(n) return C.species.byName["SPECIES_" .. n] end
    local function mv(n) return C.moves.byName["MOVE_" .. n] end
    local function types(n) local t = Pokemon.types(sp(n)); return t[1], t[2] end
    local a, b = types("CLEFAIRY"); check(a == F and b == F, "Clefairy is Fairy")
    a, b = types("AZUMARILL"); check(a == T.WATER and b == F, "Azumarill is Water/Fairy")
    a, b = types("GARDEVOIR"); check(a == T.PSYCHIC and b == F, "Gardevoir is Psychic/Fairy")
    a, b = types("MAWILE"); check(a == T.STEEL and b == F, "Mawile is Steel/Fairy")
    a, b = types("TOGETIC"); check(a == F and b == T.FLYING, "Togetic is Fairy/Flying")
    a, b = types("GENGAR"); check(a == T.GHOST and b == T.POISON, "Gengar unchanged")
    for _, n in ipairs({ "CHARM", "SWEET_KISS", "MOONLIGHT" }) do
      local def = Moves.get(mv(n))
      check(def and tonumber(def.type) == F, n .. " is Fairy: " .. tostring(def and def.type))
    end
    check(tonumber(Moves.get(mv("TACKLE")).type) == T.NORMAL, "Tackle unchanged")
    check(exports.category(mv("CHARM")) == "status", "Charm stays a status move")

    -- For the eye: the summary of a Clefairy, and the move box with Charm.
    local Runtime = require("src.core.game3.runtime")
    local Party = require("src.core.game3.party")
    local session = Runtime.getSession()
    session.party = {}
    Party.giveMon(session, sp("CLEFAIRY"), 30, "CLEFAIRY")
    local m = session.party[1]
    m.moves = { mv("CHARM"), mv("MOONLIGHT"), mv("SWEET_KISS"), mv("DOUBLE_SLAP") }
    m.pp = { 20, 5, 10, 10 }; m.maxPp = { 20, 5, 10, 10 }
    local SummaryMenu = require("src.ui.game3.summary_menu")
    local okOpen, why = pcall(SummaryMenu.openMenu, session.party, 1, { session = session })
    check(okOpen, "summary opens: " .. tostring(why))
    U.wait(60)
    if dir then U.still(game, ("%s/%s_fairy_summary1.png"):format(dir, version)) end
    U.tap(game, "right"); U.wait(40)
    if dir then U.still(game, ("%s/%s_fairy_summary2.png"):format(dir, version)) end
    U.tap(game, "right"); U.wait(40)
    if dir then U.still(game, ("%s/%s_fairy_summary3.png"):format(dir, version)) end
    for _ = 1, 4 do U.tap(game, "b"); U.wait(20) end
    U.wait(40)

    local BattleBridge = require("src.core.game3.battle_bridge")
    local Battle = require("src.core.game3.battle")
    local Ui = require("src.core.game3.battle.ui")
    check(BattleBridge.startWild(Runtime._mod, game, { species = sp("DRATINI"), level = 5 }, {}), "wild battle started")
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
    U.wait(20); U.tap(game, "a"); U.wait(30)
    check(Ui._mode == "moves", "move list open")
    if dir then U.still(game, ("%s/%s_fairy_moves.png"):format(dir, version)) end
  end)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
