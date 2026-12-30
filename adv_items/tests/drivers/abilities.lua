-- Driver: ABILITY CAP, ABILITYPATCH and the hidden abilities in a real Gen 3
-- game (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/abilities.lua
-- Both items by the buttons from the bag, what they refuse, the summary, the
-- mark through evolution, the boxes, the Day Care and a battle; then it saves.
-- ADV_PHASE=2 (after a first run) continues that save, with the mod or, with
-- DRIVER_MODS=none, without it.  Pictures in POKEPORT_SHOT_DIR.  Prints
-- PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR")
local fails, checks, E, G = 0, 0, {}, nil
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end
local function shot(name) if dir then U.still(G, ("%s/%s_ability_%s.png"):format(dir, version, name)) end end

local CAPSULE, PATCH = 745, 746
local RATTATA, NIDORINO, NIDOKING, NINCADA, SHEDINJA = 19, 33, 34, 301, 303
local MEOWTH, PICKUP, TECHNICIAN = 52, 53, 1002
local RUN_AWAY, GUTS, POISON_POINT, HUSTLE, SHEER_FORCE = 50, 62, 38, 55, 1001

local function load()
  E.Runtime, E.Bag = require("src.core.game3.runtime"), require("src.core.game3.bag")
  E.BagMenu, E.PartyMenu = require("src.ui.game3.bag_menu"), require("src.ui.game3.party_menu")
  E.Summary, E.Stack = require("src.ui.game3.summary_menu"), require("src.ui.game3.stack")
  E.Party, E.Pokemon = require("src.core.game3.party"), require("src.core.game3.pokemon")
  E.ItemsData = require("src.core.game3.items_data")
  local ours = G.mods.exports.adv_items
  E.of, E.slot = ours and ours.abilities.of, ours and ours.abilities.slot
end

local function session() return E.Runtime.getSession() end
local function left(number) return E.Bag.get(session().bag, number) or 0 end

local function newParty()
  session().party = {}
  for _, species in ipairs({ NIDORINO, RATTATA, NINCADA }) do E.Party.giveMon(session(), species, 40) end
  E.Party.giveEgg(session(), 25)
  local rattata = session().party[2]
  rattata.ability, rattata.abilityId = RUN_AWAY, RUN_AWAY
  E.Bag.add(session().bag, CAPSULE, 2)
  E.Bag.add(session().bag, PATCH, 3)
  return session().party
end

local function openBag(number)
  E.BagMenu.show(session().bag, { session = session(), pocket = "ITEMS" })
  U.wait(60)
  for _ = 1, 12 do U.tap(G, "up") U.wait(6) end  -- the bag remembers its row
  for _ = 1, 12 do
    local row = E.BagMenu.list("ITEMS")[E.BagMenu.cursor]
    if row and E.ItemsData.toNumericId(row.id) == number then break end
    U.tap(G, "down")
    U.wait(8)
  end
end

-- The item from the bag to the party menu; `name` for pictures on the way.
local function useItem(number, name)
  openBag(number)
  if name then shot(name .. "_bag") end
  U.tap(G, "a")
  U.wait(20)
  U.tap(G, "a")
  U.wait(60)
  check(E.PartyMenu.isOpen() and E.PartyMenu.mode == "use", number .. ": the party opens")
  if name then shot(name .. "_party") end
end

local function choose(place)
  while E.PartyMenu.cursor ~= place do U.tap(G, "down") U.wait(10) end
  U.tap(G, "a")
  U.wait(30)
end

local function closeAll()
  for _ = 1, 40 do
    if not E.Stack.busy() then break end
    U.tap(G, "b")
    U.wait(10)
  end
end

local function answer(button)
  U.tap(G, button)
  U.wait(30)
end

local function checkPatch(party)
  useItem(PATCH, "patch")
  choose(4)
  check(E.PartyMenu.mode == "use", "an EGG is refused")
  choose(1)
  check(E.PartyMenu.mode == "yesno", "it asks: " .. tostring(E.PartyMenu._yesNoPrompt):gsub("\n", " "))
  shot("patch_ask")
  answer("b")
  check(E.of(party[1]) == POISON_POINT and left(PATCH) == 3, "NO: nothing is spent")
  choose(1)
  answer("a")
  check(E.of(party[1]) == HUSTLE and left(PATCH) == 2, "YES: HUSTLE, and one is spent")
  check(party[1].ability == POISON_POINT, "the game's own field is as it was")
  shot("patch_done")
  answer("a")
  choose(1)
  answer("a")
  answer("a")
  check(E.of(party[1]) == POISON_POINT and left(PATCH) == 1, "used again, the ordinary one")
  choose(1)
  answer("a")
  check(left(PATCH) == 0, "the last one")
  answer("a")
  check(not E.PartyMenu.isOpen() and E.BagMenu.isOpen(), "goes back to the bag")
  closeAll()
end

local function checkCapsule(party)
  useItem(CAPSULE, "cap")
  choose(1)
  check(E.PartyMenu.mode == "message" and left(CAPSULE) == 2, "the Capsule does nothing to a hidden one")
  shot("cap_hidden")
  answer("a")
  choose(3)
  check(E.PartyMenu.mode == "message", "nor to a species with one ability")
  answer("a")
  choose(2)
  shot("cap_ask")
  answer("a")
  check(party[2].ability == GUTS and party[2].abilityNum == 1 and left(CAPSULE) == 1, "RATTATA has GUTS")
  answer("a")
  answer("b")
  check(not E.PartyMenu.isOpen() and E.BagMenu.isOpen(), "B goes back to the bag")
  closeAll()
end

-- The Capsule on MEOWTH, whose second ability is only of the later games.
local function checkLater()
  E.Party.giveMon(session(), MEOWTH, 20)
  local place = #session().party
  local mon = session().party[place]
  useItem(CAPSULE)
  choose(place)
  shot("later_ask")
  answer("a")
  check(E.of(mon) == TECHNICIAN and mon.ability == PICKUP and left(CAPSULE) == 0, "MEOWTH has TECHNICIAN")
  answer("a")
  closeAll()
  require("src.core.game3.evolution").apply(mon, MEOWTH + 1, session())
  check(E.of(mon) ~= mon.ability and E.Pokemon.abilityName(E.of(mon)) == "TECHNICIAN", "and PERSIAN keeps it")
  table.remove(session().party, place)
end

-- The whole table against the game's own.
local function checkTable()
  local wrong, both, later, hidden = {}, 0, 0, 0
  for species = 1, 411 do
    if species < 252 or species > 276 then
      local pair = E.Pokemon.abilities(species)
      local first, second = tonumber(pair[1]) or 0, tonumber(pair[2]) or 0
      local two = second ~= 0 and second ~= first
      local mon = { species = species, ability = first, abilityId = first }
      local gives = E.slot:capsuleGives(mon)
      if two then both = both + 1 elseif gives then later = later + 1 end
      if gives == first or (two and gives ~= second) then wrong[#wrong + 1] = species end
      local patch = E.slot:patchGives(mon)
      if patch then hidden = hidden + 1 end
      local named = patch and E.Pokemon.abilityName(patch)
      if patch and (patch == first or patch == gives or not named) then wrong[#wrong + 1] = species end
    end
  end
  check(both == 125 and later == 75 and hidden == 355,
    ("%d with two in the game, %d later, %d hidden"):format(both, later, hidden))
  check(#wrong == 0, "nothing twice in a species: " .. table.concat(wrong, " "))
end

local function summary(place, name)
  E.Summary.openMenu(session().party, place, { session = session() })
  U.wait(120)
  shot(name)
  U.tap(G, "right")
  U.wait(60)
  shot(name .. "2")
  closeAll()
  U.wait(30)
end

local function checkEvolution(party)
  local Evolution = require("src.core.game3.evolution")
  Evolution.apply(party[1], NIDOKING, session())
  check(E.of(party[1]) == SHEER_FORCE and party[1].ability == POISON_POINT, "NIDOKING keeps it")
  Evolution.apply(party[2], RATTATA + 1, session())
  check(party[2].ability == GUTS, "RATICATE keeps the Capsule's GUTS")
  party[3].advHidden = true
  Evolution.apply(party[3], NINCADA + 1, session())
  local shedinja = session().party[5]
  check(shedinja and shedinja.species == SHEDINJA and E.of(shedinja) == 25, "SHEDINJA has WONDER GUARD")
  check(E.Pokemon.abilityName(E.of(party[3])) == "INFILTRATOR", "NINJASK has its own")
end

local function checkKept()
  local Storage, Daycare = require("src.core.game3.storage"), require("src.core.game3.daycare")
  Storage.deposit(session(), 1, 1, 1)
  check(#session().party == 4, "in a box")
  Storage.withdraw(session(), 1, 1)
  check(E.of(session().party[5]) == SHEER_FORCE, "the boxes keep it")
  Daycare.deposit(session(), 5)
  check(#session().party == 4, "at the Day Care")
  Daycare.take(session(), 1)
  check(E.of(session().party[5]) == SHEER_FORCE, "the Day Care keeps it")
  table.insert(session().party, 1, table.remove(session().party, 5))
end

local function firstFoe()
  local Trainers = require("src.core.game3.scripting.trainers")
  for id = 1, 800 do
    local foe = Trainers.foeFromId(id)
    if foe and foe.party and #foe.party > 0 then return foe end
  end
end

-- What a battle does with an ability: reads it, copies it, names it.
local function checkBattle()
  local Bridge, Battle = require("src.core.game3.battle_bridge"), require("src.core.game3.battle")
  assert(Bridge.start(nil, G, firstFoe(), { headless = true, autoFight = false, fade = false }))
  local st, ad = Battle.getState(), Battle._adapter
  local Abilities, Engine = require("src.core.game3.battle.abilities"), require("src.core.game3.battle.engine")
  check(ad:abilityOf(st.player) == "SHEER_FORCE", "in battle: " .. tostring(ad:abilityOf(st.player)))
  check(Abilities.name("SHEER_FORCE") == "SHEER FORCE", "the battle's lines can name it")
  st.enemy.ability = POISON_POINT
  Engine.resolveMove(st.player, st.enemy, 285, 1, ad, st, {})  -- Skill Swap
  check(ad:abilityOf(st.enemy) == "SHEER_FORCE" and ad:abilityOf(st.player) == "POISON_POINT", "Skill Swap")
  Engine.resolveMove(st.player, st.enemy, 272, 1, ad, st, {})  -- Role Play
  check(ad:abilityOf(st.player) == "SHEER_FORCE", "Role Play")
  st.player.ability = 36
  Abilities.runTrace(ad)
  check(ad:abilityOf(st.player) == "SHEER_FORCE", "Trace")
  Bridge.finishPending("win")
  U.wait(60)
  local mon = session().party[1]
  check(mon.ability == POISON_POINT and E.of(mon) == SHEER_FORCE, "after it, both as they were")
end

local function checkField()
  local Encounters, seen = require("src.core.game3.encounters"), nil
  local rules = Encounters.rules()
  local before = rules.rollRocks
  rules.rollRocks = function() seen = session().party[1].ability end
  Encounters.rollRocks("NOWHERE")
  rules.rollRocks = before
  check(seen == SHEER_FORCE and session().party[1].ability == POISON_POINT, "wild POKéMON meet the hidden one")
end

local function first()
  local party = newParty()
  checkPatch(party)
  checkCapsule(party)
  checkLater()
  checkTable()
  checkEvolution(party)
  checkKept()
  checkBattle()
  checkField()
  summary(1, "summary")
  check(G:saveGame(), "saved")
end

local function second()
  local mon = session().party[1]
  check(mon.advHidden == true and mon.ability == POISON_POINT, "the save keeps the mark and the game's own")
  if E.of then
    check(E.of(mon) == SHEER_FORCE, "SHEER FORCE after continuing")
    check(E.of(session().party[2]) == GUTS, "and RATICATE's GUTS")
  end
  summary(1, E.of and "continued" or "without")
  check(session().party[1].ability == POISON_POINT, "the summary opens")
end

return function(game)
  G = game
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  local again = os.getenv("ADV_PHASE") == "2"
  game:_handleBootAction(again and { action = "continue" } or { action = "new_game", name = "ADV" })
  U.wait(240)
  local ok, err = xpcall(function() load() if again then second() else first() end end, debug.traceback)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("ADV abilities %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
