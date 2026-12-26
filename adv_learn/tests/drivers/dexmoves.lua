-- The Pokedex's moves page on the real screens: how it is announced, how it
-- opens, scrolls and closes, and that it lists what the species learns by
-- level: with Advance Movesets its pre-evolution's moves too, without it
-- the engine's learnset.
local U = require("tests.drivers.util")
local version = os.getenv("ADV_DRIVER_VERSION")
local dir = os.getenv("POKEPORT_SHOT_DIR")
local checks, fails = 0, 0

local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1 end
  print((ok and "ok   " or "FAIL ") .. what)
  return ok
end

local function shot(game, name)
  if dir then U.still(game, ("%s/%s_%s.png"):format(dir, version, name)) end
end

local function tap(game, key, wait)
  U.tap(game, key)
  U.wait(wait or 20)
end

local function testPage(game, shown, species)
  local P = require("src.core.game3.pokemon")
  local movesets = game.mods.exports.adv_movesets
  local list = (movesets and movesets.lineMoves or P.learnset)(species)
  local page = shown()
  if not check(page ~= nil, "the moves page opens") then return end
  check(#page.rows == #list, ("it lists the species' %d moves (%d)"):format(#list, #page.rows))
  local last = list[#list]
  check(page.rows[#list].name == P.moveName(last[2] or last.move), "in order")
  shot(game, "dexmoves_top")
  for _ = 1, 30 do tap(game, "down", 3) end
  check(page.first == math.max(1, #list - 7), "it scrolls to the last row and stops")
  shot(game, "dexmoves_end")
end

-- Walks to the MOVES tab, past it and back, then opens it.  Emerald has
-- CANCEL after it; in Ruby and Sapphire it is the last.
local function openHoenn(game, D)
  tap(game, "a", 200)
  local s = D.active()
  local size = version == "emerald" and 2 or 3
  for _ = 0, size do tap(game, "right") end
  check(s.selectedScreen == size, "MOVES sits after SIZE")
  shot(game, "dexmoves_tab")
  tap(game, "right")
  check(s.selectedScreen == 3, "and only CANCEL can come after MOVES")
  shot(game, "dexmoves_cancel")
  if version == "emerald" then tap(game, "left") end
  tap(game, "a")
  return s
end

local function testHoenn(game, D, shown, species, unowned)
  local s = openHoenn(game, D)
  testPage(game, shown, species)
  tap(game, "b")
  check(not shown() and s.fn == "infoInput", "B goes back to the info screen")
  tap(game, "start")
  check(shown() ~= nil, "START opens it too")
  tap(game, "b")
  tap(game, "down", 240)
  check(D.speciesOf(s.info.dexNum) == unowned and not s.info.owned, "the next species is only seen")
  tap(game, "a")
  check(not shown(), "no moves page for a species that is only seen")
  tap(game, "left")
  tap(game, "a", 200)
  check(s.page == D.PAGE.SIZE or s.page == D.PAGE.INFO, "SIZE still answers")
end

local function testFrlg(game, D, shown, species, unowned)
  tap(game, "a", 40)
  check(D.screen == "data" and D.dataPage == 1, "page 1 as in the cart")
  tap(game, "a")
  shot(game, "dexmoves_page2")
  check(D.dataPage == 2 and not shown(), "page 2 as in the cart")
  tap(game, "a")
  testPage(game, shown, species)
  tap(game, "b")
  check(D.dataPage == 2 and not shown(), "B goes back to page 2")
  tap(game, "a")
  tap(game, "a")
  check(D.screen == "ordered_list", "A on the last page goes back to the list")
  tap(game, "a", 40)
  tap(game, "down", 40)
  tap(game, "a")
  shot(game, "dexmoves_unowned")
  check(D.selectedSpecies == unowned and D.dataPage == 2, "the next species is only seen")
  tap(game, "a")
  check(D.screen == "ordered_list" and not shown(), "there A leaves, as in the cart")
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
    local Dex = require("src.core.game3.dex")
    local rse = version ~= "firered" and version ~= "leafgreen"
    local species, unowned = rse and 278 or 2, rse and 279 or 3
    Dex.setSeen(session.dex, species)
    Dex.setCaught(session.dex, species)
    Dex.setSeen(session.dex, unowned)
    local D = require("src.ui.game3.screens").get("pokedex", session)
    local shown = game.mods.exports.adv_learn.movesPage
    D.show(session.dex, { session = session, mode = not rse and "kanto" or nil })
    U.wait(120)
    tap(game, "down", 60)  -- the second of the list
    local test = rse and testHoenn or testFrlg
    test(game, D, shown, species, unowned)
  end)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
