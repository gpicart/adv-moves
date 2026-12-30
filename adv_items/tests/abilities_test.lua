-- Hidden abilities and the two items that change a Pokemon's
-- (src/abilities/) on stand-in engine modules.  Real menus and battles are
-- the driver's job (tests/drivers/abilities.lua).
package.path = "./?.lua;" .. package.path
local Hidden = require("adv_items.src.abilities.Hidden")
local Second = require("adv_items.src.abilities.Second")
local Names = require("adv_items.src.abilities.Names")
local Slot = require("adv_items.src.abilities.Slot")
local Showing = require("adv_items.src.abilities.Showing")
local Items = require("adv_items.src.abilities.Items")
local Picker = require("adv_items.src.abilities.Picker")
local Patch = require("adv_items.src.shared.Patch")
local t = require("shared.tests.kit").new()
t.ok = t.check
function t.same(got, want, msg)
  t.check(got == want, ("%s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

local GEN3 = { "STENCH", "DRIZZLE", "SPEED_BOOST", "BATTLE_ARMOR", "STURDY", "DAMP", "LIMBER", "SAND_VEIL",
  "STATIC", "VOLT_ABSORB", "WATER_ABSORB", "OBLIVIOUS", "CLOUD_NINE", "COMPOUND_EYES", "INSOMNIA", "COLOR_CHANGE",
  "IMMUNITY", "FLASH_FIRE", "SHIELD_DUST", "OWN_TEMPO", "SUCTION_CUPS", "INTIMIDATE", "SHADOW_TAG", "ROUGH_SKIN",
  "WONDER_GUARD", "LEVITATE", "EFFECT_SPORE", "SYNCHRONIZE", "CLEAR_BODY", "NATURAL_CURE", "LIGHTNING_ROD",
  "SERENE_GRACE", "SWIFT_SWIM", "CHLOROPHYLL", "ILLUMINATE", "TRACE", "HUGE_POWER", "POISON_POINT", "INNER_FOCUS",
  "MAGMA_ARMOR", "WATER_VEIL", "MAGNET_PULL", "SOUNDPROOF", "RAIN_DISH", "SAND_STREAM", "PRESSURE", "THICK_FAT",
  "EARLY_BIRD", "FLAME_BODY", "RUN_AWAY", "KEEN_EYE", "HYPER_CUTTER", "PICKUP", "TRUANT", "HUSTLE", "CUTE_CHARM",
  "PLUS", "MINUS", "FORECAST", "STICKY_HOLD", "SHED_SKIN", "GUTS", "MARVEL_SCALE", "LIQUID_OOZE", "OVERGROW",
  "BLAZE", "TORRENT", "SWARM", "ROCK_HEAD", "DROUGHT", "ARENA_TRAP", "VITAL_SPIRIT", "WHITE_SMOKE", "PURE_POWER",
  "SHELL_ARMOR", "CACOPHONY", "AIR_LOCK" }

local NIDOKING, NINCADA, SHEDINJA, ODDISH = 34, 301, 303, 43
local PAIRS = { [52] = { 53, 0 },
  [NIDOKING] = { 38, 0 }, [NINCADA] = { 14, 0 }, [SHEDINJA] = { 25, 0 }, [ODDISH] = { 34, 0 },
  [19] = { 50, 62 }, [80] = { 12, 20 }, [94] = { 26, 26 } }
local SHEER_FORCE = 1001

local function numbers()
  local byId = {}
  for i, key in ipairs(GEN3) do byId[i] = key end
  return byId
end

local function newSlot()
  local byId = numbers()
  Names.install({ Adapter = { ABILITY_BY_ID = byId }, Patch = Patch,
    Pokemon = { abilityName = function(id) return byId[id] end },
    SummaryData = { abilityDescription = function() return "theirs" end } })
  return Slot.new({ hidden = Hidden, second = Second, abilityById = byId,
    abilities = function(species) return PAIRS[species] end, speciesOf = function(mon) return mon.species end })
end

local function newMon(species, ability)
  return { species = species, ability = ability, abilityId = ability, name = "NIDOKING" }
end

local function testTable()
  local seen, species, later, used = {}, 0, 0, {}
  for _, row in ipairs(Names.ROWS) do
    t.ok(not seen[row[1]], row[1] .. " once")
    t.ok(#row[1] <= 12 and #(row[2]:gsub("[\128-\255]+", "x")) <= 30, row[1] .. " fits the summary")
    seen[row[1]] = true
  end
  local taken = {}
  for key, list in pairs(Hidden) do
    for _, id in ipairs(list) do
      t.ok(not taken[id], id .. " has one hidden ability")
      taken[id], species = true, species + 1
      if seen[key] then later, used[key] = later + 1, true end
    end
  end
  t.same(#Names.ROWS, 62, "later abilities")
  t.same(species, 355, "species with a hidden ability")
  t.same(later, 232, "of them, with a later one")
  for key in pairs(seen) do t.ok(used[key], key .. " is somebody's") end
end

local function testNames()
  local byId, Pokemon = numbers(), { abilityName = function(id) return "ROM " .. id end }
  local SummaryData = { abilityDescription = function(_, name) return "ROM " .. name end }
  Names.install({ Adapter = { ABILITY_BY_ID = byId }, Pokemon = Pokemon, SummaryData = SummaryData, Patch = Patch })
  t.same(byId[SHEER_FORCE], "SHEER_FORCE", "the engine finds it by number")
  t.same(Pokemon.abilityName(SHEER_FORCE), "SHEER FORCE", "its name")
  t.same(SummaryData.abilityDescription(SHEER_FORCE, "x"), "Trades effects for power.", "its line")
  t.same(Pokemon.abilityName(38) .. SummaryData.abilityDescription(38, "y"), "ROM 38ROM y", "the games' own")
end

local function testCapsule()
  local slot, mon = newSlot(), newMon(19, 50)
  t.same(slot:capsuleGives(mon), 62, "the other one")
  slot:useCapsule(mon)
  t.same(mon.ability .. "," .. mon.abilityId .. "," .. mon.abilityNum, "62,62,1", "in the game's own fields")
  slot:useCapsule(mon)
  t.same(mon.ability .. "," .. mon.abilityNum, "50,0", "and back")
  t.same(select(2, slot:capsuleGives(newMon(ODDISH, 34))), "one", "one ability: nothing")
  t.same(select(2, slot:capsuleGives(newMon(94, 26))), "one", "the same one twice: nothing")
  slot:usePatch(mon)
  t.same(select(2, slot:capsuleGives(mon)), "hidden", "with the hidden one out: nothing")
end

local function testPatch()
  local slot, mon = newSlot(), newMon(NIDOKING, 38)
  t.same(slot:of(mon), 38, "the ordinary one")
  t.same(slot:patchGives(mon), SHEER_FORCE, "gives the hidden one")
  slot:usePatch(mon)
  t.same(slot:of(mon), SHEER_FORCE, "which is out")
  t.same(mon.ability, 38, "the game's own field is as it was")
  t.same(slot:patchGives(mon), 38, "used again, the ordinary one")
  slot:usePatch(mon)
  t.same(mon.advHidden, nil, "and no mark is left")
  t.same(select(2, slot:patchGives(newMon(SHEDINJA, 25))), "none", "Shedinja has none")
  local evolved = newMon(SHEDINJA, 25)
  evolved.advHidden = true
  t.same(slot:of(evolved), 25, "a mark from Nincada does nothing to it")
end

-- Machop's line has none; Meowth has PICKUP, and TECHNICIAN later on.
local function testSecond()
  local slot, mon, count, taken = newSlot(), newMon(52, 53), 0, {}
  for key, list in pairs(Second) do
    for _, id in ipairs(list) do
      count = count + 1
      t.ok(not taken[id], key .. ": " .. id .. " once")
      taken[id] = true
    end
  end
  t.same(count, 75, "species with a second one only later")
  t.same(slot:capsuleGives(mon), 1002, "TECHNICIAN")
  slot:useCapsule(mon)
  t.same(slot:of(mon) .. "," .. mon.ability, "1002,53", "out, and the game's field as it was")
  t.same(slot:capsuleGives(mon), 53, "used again, PICKUP")
  local hidden = slot:patchGives(mon)
  slot:usePatch(mon)
  t.same(slot:of(mon), hidden, "the hidden one goes first")
  t.same(slot:patchGives(mon), 1002, "and the Patch takes it back to the one it had")
  slot:usePatch(mon)
  slot:useCapsule(mon)
  t.same(tostring(mon.advSecond) .. slot:of(mon), "nil53", "no mark is left")
end

local function testDuring()
  local slot, mon, other = newSlot(), newMon(NIDOKING, 38), newMon(ODDISH, 34)
  mon.advHidden, mon.abilityNum = true, 0
  local a, b = Showing.during(slot, { mon, other }, function(x)
    t.same(mon.ability + mon.abilityId, 2 * SHEER_FORCE, "in the game's field meanwhile")
    t.same(mon.abilityNum, nil, "Ruby's summary looks at the place first")
    t.same(other.ability, 34, "the others as they are")
    return x, 2
  end, 1)
  t.same(a + b, 3, "answers what the call did")
  t.same(mon.ability .. "," .. mon.abilityNum, "38,0", "and back")
  local ok, why = pcall(Showing.during, slot, { mon }, function() error("broken", 0) end)
  t.same(tostring(ok) .. why .. mon.ability, "falsebroken38", "back after an error too")
end

local function testShowing()
  local slot, mon = newSlot(), newMon(NIDOKING, 38)
  mon.advHidden = true
  local function saw() return mon.ability end
  local env = { slot = slot, Patch = Patch, party = function() return { mon } end,
    State = { makeBattler = function(m) return { mon = m, ability = m.ability } end },
    Summary = { _party = { mon }, _cursor = 1, draw = saw }, EmeraldSummary = { draw = saw },
    RubySummary = { _loaded = mon, draw = saw },
    Encounters = { onStep = saw, rollSweetScent = saw, rollRocks = saw, rollFishing = saw },
    Daycare = { eggCyclesToSubtract = saw }, AmbientCry = { play = saw }, MatchCall = { tryStartMatchCall = saw } }
  Showing.install(env)
  t.same(env.State.makeBattler(mon).ability, SHEER_FORCE, "the battler has it")
  t.same(mon.ability, 38, "and its Pokemon does not")
  for _, fn in ipairs({ env.Summary.draw, env.EmeraldSummary.draw, env.RubySummary.draw, env.Encounters.onStep,
    env.Daycare.eggCyclesToSubtract, env.AmbientCry.play, env.MatchCall.tryStartMatchCall }) do
    t.same(fn(), SHEER_FORCE, "asked while it shows")
  end
end

-- The party menu, answering `yes` to every question.
local function newMenu(yes)
  local menu = { said = {} }
  function menu.close() menu.closed = true end
  function menu.showMessage(text, after) menu.said[#menu.said + 1] = text after() end
  function menu.showYesNo(text, answer) menu.said[#menu.said + 1] = text answer(yes) end
  return menu
end

local function newBag(yes, count)
  local env = { slot = newSlot(), menu = newMenu(yes), left = count, sound = function() end }
  env.nameOf = function(mon) return mon.name end
  env.abilityName = function(id) return "ABILITY " .. id end
  env.has = function() return env.left > 0 end
  env.spend = function() env.left = env.left - 1 end
  return env
end

local CAPSULE, PATCH = Items.ROWS[1], Items.ROWS[2]

local function testUse()
  local env, mon = newBag(true, 2), newMon(NIDOKING, 38)
  Items.chosen(env, PATCH, mon)
  t.same(env.menu.said[1], "Change NIDOKING's ability\nto ABILITY 1001?", "asks")
  t.same(env.menu.said[2], "NIDOKING's ability is now\nABILITY 1001!", "tells")
  t.same(mon.advHidden and env.left, 1, "one is spent")
  t.same(env.menu.mode, "use", "another Pokemon can follow")
  Items.chosen(env, PATCH, mon)
  t.same(tostring(mon.advHidden) .. env.left .. tostring(env.menu.closed), "nil0true", "the last one closes the menu")
end

local function testNotSpent()
  local env, mon = newBag(false, 1), newMon(NIDOKING, 38)
  Items.chosen(env, PATCH, mon)
  t.same(tostring(mon.advHidden) .. env.left .. env.menu.mode, "nil1use", "NO: nothing changes")
  Items.chosen(env, CAPSULE, newMon(ODDISH, 34))
  t.same(env.menu.said[2] .. env.left, Items.TEXT.one .. "1", "refused, and why")
  Items.chosen(env, CAPSULE, nil)
  t.ok(env.menu.closed, "CANCEL closes")
  t.same(Items.use({ party = function() return {} end }, CAPSULE), "failed", "nobody in the party")
end

local function testRecords()
  local effects, items = {}, {}
  local refused = Items.register({
    item_effects = { register = function(_, id, rec) effects[id] = rec end },
    items = { register = function(_, id, rec)
      items[rec.index] = rec
      t.ok(#rec.name <= 12, id .. " fits a mart")
      for line in rec.description:gmatch("[^\n]+") do t.ok(#line <= 20, id .. "'s line fits: " .. line) end
      if id == "ABILITYPATCH" then return nil, "taken" end
      return rec
    end } }, function(row) return row.id end)
  t.same(table.concat(refused), "ABILITYPATCH (taken)", "a refused one is told")
  t.same(items[745].price .. "," .. items[746].price, "6000,14000", "prices")
  t.same(effects[items[745].effect].use(), "ABILITY_CAP", "its effect")
end

-- A trainer's row: the ability by name, and its mark on the battle's Pokemon.
local function testTrainerRows()
  local slot = newSlot()
  t.same(slot:laterOf(NIDOKING).SHEER_FORCE, "advHidden", "a hidden one")
  t.same(slot:laterOf(NIDOKING).RIVALRY, "advSecond", "a second one")
  t.same(next(slot:laterOf(94)), nil, "Gengar has none")
  local row = { advSecond = true }
  t.same(slot:give(row, NIDOKING, "MULTISCALE"), false, "not its own")
  t.same(row.advSecond, true, "and stays as it was")
  t.same(slot:give(row, NIDOKING, "SHEER_FORCE"), true, "its own")
  t.ok(row.advHidden == true and row.advSecond == nil, "one mark only")

  local seen
  local State = { new = function(opts) seen = opts return "st" end }
  local Battle = {}
  function Battle.start(opts)
    if opts.busy then return nil, "busy" end
    local party = opts.foeParty or {}
    for i in ipairs(opts.foe.party or {}) do party[i] = party[i] or {} end
    State.new({ foeMon = {}, foeParty = party })
    return true
  end
  require("adv_items.src.abilities.TrainerRows").install({ Battle = Battle, State = State, Patch = Patch })
  local team = { party = { row, {}, { advSecond = true } } }
  t.same(Battle.start({ foe = team }), true, "the battle's own answer")
  t.ok(seen.foeMon.advHidden and seen.foeParty[1].advHidden, "the lead, in both places")
  t.ok(not seen.foeParty[2].advHidden and seen.foeParty[3].advSecond, "each its own")
  for name, more in pairs({ wild = { wild = true }, link = { link = true }, built = { foeParty = { {} } } }) do
    more.foe = team
    Battle.start(more)
    t.ok(not seen.foeMon.advHidden and not seen.foeParty[1].advHidden, name .. ": none")
  end
  t.same(select(2, Battle.start({ foe = team, busy = true })), "busy", "why it did not start")
  State.new({ foeMon = {}, foeParty = { {} } })
  t.ok(not seen.foeMon.advHidden, "nothing left for the next")
end

local function testPictures()
  local art = require("adv_items.src.abilities.ItemArt")
  for _, row in ipairs(Items.ROWS) do
    t.same(#art[row.id].rows, 24, row.id .. "'s picture")
    for _, line in ipairs(art[row.id].rows) do
      t.same(#line, 24, "a whole row")
      for c in line:gmatch("[^.]") do t.ok(art[row.id].colors[c], "a colour for " .. c) end
    end
  end
end

local function testPicker()
  local shown
  local env = { Patch = Patch, session = function() return { party = { "a", "b" } } end,
    able = function(_, mon) return mon == "a" end,
    PartyMenu = { isOpen = function() return shown ~= nil end, show = function(_, _, opts) shown = opts end },
    ItemsData = { fieldUseKind = function() return "mod" end },
    Evolution = { itemCheck = function() return "stone" end } }
  local open, picked = Picker.install(env), "nobody"
  t.same(env.ItemsData.fieldUseKind(745), "mod", "in the bag, as any item")
  open(CAPSULE, function(mon) picked = mon end)
  t.same(env.ItemsData.fieldUseKind(745), "evo", "in the party menu, as a stone")
  t.same(env.ItemsData.fieldUseKind(746), "mod", "the others as they are")
  t.same(env.Evolution.itemCheck("a", 745), true, "able")
  t.same(env.Evolution.itemCheck("b", 745), false, "not able")
  t.same(env.Evolution.itemCheck("a", 95), "stone", "a real stone as ever")
  shown.onSelect(2)
  t.same(picked, "b", "chosen")
  shown.onSelect(nil)
  t.same(picked, nil, "CANCEL")
  shown.onClose()
  t.same(env.ItemsData.fieldUseKind(745), "mod", "closed")
end

testTable()
testNames()
testCapsule()
testPatch()
testSecond()
testDuring()
testShowing()
testUse()
testNotSpent()
testRecords()
testTrainerRows()
testPictures()
testPicker()
t.finish()
