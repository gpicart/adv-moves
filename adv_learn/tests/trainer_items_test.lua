-- EV TRAINER, IV TRAINER and NATURE TEA (adv_learn/src/training): when they
-- work, what they say, their drawings, and who gives them where.  The bag and
-- the scene in a real game are the driver's job (drivers/trainer_items.lua).
package.path = "./?.lua;" .. package.path
local t = require("shared.tests.kit").new()
local Items = require("adv_learn.src.training.Items")
local Gift = require("adv_learn.src.training.Gift")
local Meeting = require("adv_learn.src.training.Meeting")
local Places = require("adv_learn.src.training.Places")
local Visits = require("adv_learn.src.training.Visits")
local ItemArt = require("adv_learn.src.training.ItemArt")

local function same(got, want, msg)
  t.check(got == want, ("%s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

-- A world where the visit ends in `w.result`.
local function newWorld()
  local w = { money = 9000, on = true, map = "EM_ROUTE101", party = { {} }, result = Visits.RESULTS.DONE }
  w.env = {
    visits = {
      RESULTS = Visits.RESULTS,
      offer = function() return { money = function() return w.money end } end,
      price = function() return 500 end,
      visit = function(_, person, choose, done)
        choose(function(mon) w.served = { person, mon } done(w.result) end)
      end,
    },
    person = function(id) return id end, on = function() return w.on end, map = function() return w.map end,
    party = function() return w.party end, choose = function(done) w.asked = true done(w.party[1]) end,
    say = function(text) w.said = text end,
  }
  return w
end

local function refused(set, text, msg)
  local w = newWorld()
  set(w)
  local answer, lines = Items.use(w.env, Items.ROWS[1])
  same(answer, "failed", msg)
  same(lines and lines[1], text, "and says why")
  t.check(not w.asked, "without the party")
end

local function testUse()
  refused(function(w) w.on = false end, Items.TEXT.off, "TRAINERS on OFF")
  refused(function(w) w.map = "EM_BATTLE_FRONTIER_BATTLE_DOME_BATTLE_ROOM" end, Items.TEXT.place, "in a facility")
  refused(function(w) w.party = {} end, Items.TEXT.alone, "nobody in the party")
  refused(function(w) w.money = 499 end, Items.TEXT.poor, "not enough money")
  local R = Visits.RESULTS
  for _, row in ipairs(Items.ROWS) do
    local w = newWorld()
    same(Items.use(w.env, row), "kept", row.name .. " is not used up")
    same(w.served[1], row.person, "whose service")
    same(w.said, row.done, "and it says so")
  end
  for result, text in pairs({ [R.EGG] = Items.TEXT.egg, [R.STUCK] = Items.TEXT.stuck, [R.CANCELLED] = false }) do
    local w = newWorld()
    w.result = result
    Items.use(w.env, Items.ROWS[1])
    same(w.said or false, text, "the result " .. result)
  end
end

local function testWhere()
  for map, open in pairs({ EM_ROUTE101 = true, EM_BATTLE_FRONTIER_OUTSIDE_WEST = true, FR_TRADE_CENTER = false,
    EM_BATTLE_FRONTIER_BATTLE_TOWER_LOBBY = true, EM_BATTLE_FRONTIER_BATTLE_TOWER_BATTLE_ROOM = false,
    EM_SLATEPORT_CITY_BATTLE_TENT_BATTLE_ROOM = false, EM_SLATEPORT_CITY_BATTLE_TENT_LOBBY = true,
    EM_TRAINER_HILL_2F = false, EM_TRAINER_HILL_ENTRANCE = true, FR_TRAINER_TOWER_LOBBY = true,
    FR_TRAINER_TOWER_3F = false, JO_VIOLET_CENTER = true }) do
    same(Items.isOpenAt(map), open, map)
  end
  for map, center in pairs({ EM_OLDALE_TOWN_POKEMON_CENTER_1F = true, FR_INDIGO_PLATEAU_POKEMON_CENTER_1F = false,
    EM_OLDALE_TOWN_POKEMON_CENTER_2F = false, JO_VIOLET_CENTER = true, JO_LEAGUE_CENTER = false,
    JO_RUINS_RESEARCH_CENTER = false, FR_TRADE_CENTER = false, EM_ROUTE101 = false }) do
    same(Gift.isCenter(map), center, "a center, " .. map)
  end
end

-- What the engine is told, and that two mods' numbers never meet.
local function testRegister()
  local effects, items = {}, {}
  local content = {
    item_effects = { register = function(_, id, row) effects[id] = row end },
    items = { register = function(_, id, row) items[id] = row return id ~= "NATURE_TEA", "taken" end },
  }
  local refusedOnes = Items.register(content, function(row) return row.person end)
  same(refusedOnes[1], "NATURE_TEA (taken)", "tells what was refused")
  for _, row in ipairs(Items.ROWS) do
    local item = items[row.id]
    t.check(item.index >= 800 and item.index < 900, row.id .. ": its own hundred")
    same(effects[item.effect].use(), row.person, "its own effect")
    for line in (row.description .. "\n"):gmatch("(.-)\n") do
      t.check(#line <= 20, "fits in Emerald's bag: " .. line)
    end
    t.check(ItemArt.ART and ItemArt.ART[row.id] or ItemArt[row.id], row.id .. ": has a drawing")
  end
end

local function newBundle()
  return { events = { MAP = {} }, scripts = {}, text = {} }
end

local function testGift()
  local met, bundle = false, newBundle()
  local env = { toText = function(s) return s end, met = function() return met end, items = Items.ROWS }
  local function said()
    local list = {}
    for _, row in ipairs(bundle.scripts[Gift.KEY]) do
      if row.op == "message" then
        t.check(bundle.text[row[1]], "there are words for " .. row[1])
        list[#list + 1] = row[1]:match("[^:]+$")
      end
      if row.op == "call" then t.check(bundle.scripts[row[1]], "there is a script " .. row[1]) end
    end
    return table.concat(list, " ")
  end
  Gift.prepare(Meeting, bundle, "MAP", { 1, 2, 3 }, "names", env)
  same(said(), "stranger names why ev iv nature bye", "who never met them")
  local frames = bundle.events.MAP.mapScripts.onFrame
  same(#frames, 1, "it waits at the door")
  table.insert(frames, 1, { script = "the game's own" })
  Gift.withdraw(Meeting, bundle, "MAP")
  same(#frames == 1 and frames[1].script, "the game's own", "and leaves only its own row")
  met, bundle = true, newBundle()
  Gift.prepare(Meeting, bundle, "MAP", { 1, 2, 3 }, "names", env)
  same(said(), "known why ev iv nature bye", "who had met them")
end

local function testChampion()
  local won = {}
  local function region(id) return { id = id, league = function() return won[id] end } end
  local World = { regions = function(find) return find and { region("hoenn"), region("kanto") } or {} end }
  local function find() return { exports = { drawnRegions = function() return { region("johto") } end } } end
  local function no() return false end
  same(Places.isChampion(World, nil, no), false, "one region, before its League")
  same(Places.isChampion(World, nil, function() return true end), true, "and after")
  same(Places.isChampion(World, find, function() return true end), false, "the sea's regions say it, not the game")
  for _, id in ipairs({ "hoenn", "kanto", "johto" }) do
    won = { [id] = true }
    same(Places.isChampion(World, find, no), true, "the League of " .. id)
  end
end

testUse()
testWhere()
testRegister()
testGift()
testChampion()
t.finish()
