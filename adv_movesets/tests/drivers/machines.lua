-- Driver: the new TMs in a real Gen 3 game (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_movesets/tests/drivers/machines.lua
-- The bag holds all 49 beside the game's own; each names its move, teaches
-- it to a species that learns it and to no other; one is taught with the
-- buttons, and stays in the bag beside Advance Learning (alone it is used
-- up); an egg takes one from its father; a save keeps them.  ADV_PHASE=2
-- (after a first run) continues that save and turns NEW MOVES off;
-- ADV_PHASE=3 continues it so, and turns it on again.  Pictures of the bag
-- in POKEPORT_SHOT_DIR.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR")
local phase = os.getenv("ADV_PHASE") or "1"
local frlg = version == "firered" or version == "leafgreen"
local TM_HEX, GASTLY, BULBASAUR = 763, 92, 1
local fails, checks, E = 0, 0, {}
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end

local function load(game)
  E.Bag, E.Items = require("src.core.game3.bag"), require("src.core.game3.items_data")
  E.Pokemon, E.ItemUse = require("src.core.game3.pokemon"), require("src.core.game3.item_use")
  E.Party, E.PartyMenu = require("src.core.game3.party"), require("src.ui.game3.party_menu")
  E.session = require("src.core.game3.runtime").getSession()
  local exports = assert(game.mods.exports.adv_movesets, "adv_movesets did not load")
  E.set, E.moves = exports.machines, exports.NewMoves
  E.reusable = game.mods.exports.adv_learn ~= nil
end

local function numbers()
  local list = {}
  for number in pairs(E.set) do list[#list + 1] = number end
  table.sort(list)
  return list
end

local function setMoves(mon, moves)
  mon.moves, mon.pp, mon.maxPp = {}, {}, {}
  for i, m in ipairs(moves) do
    mon.moves[i], mon.pp[i], mon.maxPp[i] = m, E.Pokemon.movePp(m), E.Pokemon.movePp(m)
  end
end

local function checkBag()
  local added = 0
  for _, id in ipairs({ 289, 293, 339 }) do E.Bag.add(E.session.bag, id, 1) end
  for _, number in ipairs(numbers()) do
    if E.Bag.add(E.session.bag, number, 1) then added = added + 1 end
  end
  check(added == 49, added .. " new TMs in the bag")
  local slots = E.session.bag.pockets.TM_CASE
  check(#slots == 52, "all in the TM pocket (" .. #slots .. ")")
end

-- FireRed and LeafGreen: HMs first.  The others: HMs last, after TM99; a
-- place of the list gives that TM to the PC.
local function checkOrder()
  local bag, ids = E.session.bag, {}
  for i, row in ipairs(E.Bag.listPocket(bag, "TM_CASE")) do ids[i] = E.Items.toNumericId(row.id) end
  local want = numbers()
  table.insert(want, 1, 289); table.insert(want, 2, 293)
  table.insert(want, frlg and 1 or #want + 1, 339)
  check(table.concat(ids, " ") == table.concat(want, " "),
    "TM51 follows the game's TMs, HMs " .. (frlg and "first" or "last"))
  if frlg then return end
  check(require("src.core.game3.storage").depositItem(E.session, "TM_CASE", 3, 1)
    and not E.Bag.has(bag, 751, 1), "the third place gives TM51 to the PC")
  E.Bag.add(bag, 751, 1)
  check(E.Bag.removeSlot(bag, "TM_CASE", 3, 1) and not E.Bag.has(bag, 751, 1) and E.Bag.has(bag, 339, 1),
    "and the third place taken is TM51")
  E.Bag.add(bag, 751, 1)
end

-- Every TM on a species that learns it and on one that does not.
local function checkTeaching()
  local mon = E.session.party[1]
  local bad = {}
  for _, number in ipairs(numbers()) do
    local tm = E.set[number]
    local yes, no
    for species = 1, 411 do
      if E.Pokemon.canLearnTmItem(species, number) then yes = yes or species else no = no or species end
    end
    mon.species, mon.speciesId = no, no
    setMoves(mon, { 10 })
    local refused = not E.ItemUse.useTm(E.session, E.session.bag, number, 1)
    mon.species, mon.speciesId = yes or 0, yes
    local taught = yes and E.ItemUse.useTm(E.session, E.session.bag, number, 1)
      and E.Pokemon.knowsMove(mon, tm.move) and E.Bag.has(E.session.bag, number, 1) == E.reusable
    if yes and not E.reusable then E.Bag.add(E.session.bag, number, 1) end
    if not (refused and taught) then bad[#bad + 1] = tm.id end
  end
  check(#bad == 0, "each teaches who learns it, and only them " .. table.concat(bad, " "))
  mon.species, mon.speciesId = GASTLY, GASTLY
  setMoves(mon, { 10 })
end

local function shot(game, name)
  if dir then U.still(game, ("%s/%s_%s.png"):format(dir, version, name)) end
end

local function checkBagScreen(game)
  local Case, Menu = require("src.ui.game3.tm_case"), require("src.ui.game3.bag_menu")
  if frlg then Case.show(E.session, E.session.bag, {}) else Menu.show(E.session.bag, { session = E.session }) end
  U.wait(60)
  if not frlg then
    for _ = 1, 5 do
      if Menu.currentPocket() == "TM_CASE" then break end
      U.tap(game, "right"); U.wait(40)
    end
  end
  for i = 1, 52 do
    U.tap(game, "down")
    U.wait(6)
    if i == 2 or i == 16 or i == 35 or i == 50 then U.wait(20); shot(game, "machines_bag" .. i) end
  end
  check(frlg or Menu.currentPocket() == "TM_CASE", "the whole list drawn")
  local Screen = frlg and Case or Menu
  Screen.close()
  U.wait(40)
end

local function checkButtons(game)
  local mon = E.session.party[1]
  E.PartyMenu.show(E.session.party, { session = E.session, bag = E.session.bag, mode = "use", item = TM_HEX })
  U.wait(60)
  shot(game, "machines_able")
  for _ = 1, 8 do
    if not E.PartyMenu.open then break end
    U.tap(game, "a"); U.wait(40)
  end
  check(E.Pokemon.knowsMove(mon, E.set[TM_HEX].move), "party menu: TM63 teaches Hex")
  check(E.Bag.has(E.session.bag, TM_HEX, 1) == E.reusable,
    "party menu: TM63 " .. (E.reusable and "stays in the bag" or "is used up, without Advance Learning"))
  if not E.reusable then E.Bag.add(E.session.bag, TM_HEX, 1) end
  if E.PartyMenu.open then E.PartyMenu.close() end
  U.wait(30)
end

local function checkEgg()
  local Breeding = require("src.core.game3.breeding")
  local function parent(species, moves)
    local mon = E.Party.giveMon(E.session, species, 20, "X") and E.session.party[#E.session.party]
    setMoves(mon, moves)
    return mon
  end
  local hex = E.set[TM_HEX].move
  local father, mother = parent(GASTLY, { hex }), parent(GASTLY, { 95 })
  local egg = parent(GASTLY, { 95 })
  Breeding.buildEggMoveset(egg, father, mother)
  check(E.Pokemon.knowsMove(egg, hex), "an egg takes Hex from its father")
  local other = parent(BULBASAUR, { 33 })
  Breeding.buildEggMoveset(other, father, mother)
  check(not E.Pokemon.knowsMove(other, hex), "an egg that can't learn Hex does not")
end

local function first(game)
  E.Party.giveMon(E.session, GASTLY, 30, "GASTLY")
  checkBag()
  checkOrder()
  checkTeaching()
  checkButtons(game)
  checkBagScreen(game)
  checkEgg()
  check(game:saveGame() ~= false, "saved")
end

-- NEW MOVES for the next start.
local function setNewMoves(game, on)
  local options = game.options
  options.modOptions = options.modOptions or {}
  options.modOptions.adv_movesets = options.modOptions.adv_movesets or {}
  options.modOptions.adv_movesets.newmoves = on
  game:writeOptions()
end

local function again(game)
  local held = 0
  for _, number in ipairs(numbers()) do
    if E.Bag.has(E.session.bag, number, 1) then held = held + 1 end
  end
  check(held == 49, "the save kept them (" .. held .. ")")
  local on = E.moves.on
  check(on == (phase == "2"), "NEW MOVES is " .. (on and "on" or "off"))
  check(E.Pokemon.canLearnTmItem(GASTLY, TM_HEX) == on, "who can learn follows NEW MOVES")
  check(E.Items.displayName(TM_HEX) == "TM63", "the name")
  setNewMoves(game, phase == "3")
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction(phase == "1" and { action = "new_game", name = "ADV" } or { action = "continue" })
  U.wait(240)
  local ok, err = pcall(function()
    load(game)
    if phase == "1" then first(game) else again(game) end
  end)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
