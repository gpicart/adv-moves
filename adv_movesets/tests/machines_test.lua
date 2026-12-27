-- The TMs of the new moves (src/Machines.lua, TeachData.lua) on stand-in
-- engine modules.  The real bags are the driver's job
-- (tests/drivers/machines.lua).
package.path = "./?.lua;" .. (os.getenv("ENGINE") or ".upstream") .. "/?.lua;" .. package.path
local function load(name) return require("adv_movesets.src." .. name) end
local Machines, Patch = load("Machines"), load("shared.Patch")
local data, movesets = load("TeachData"), load("MovesetData")
local records = load("NewMoves").collect(load).records

local failures, checks = 0, 0
local function check(ok, msg)
  checks = checks + 1
  if not ok then failures = failures + 1; print("FAIL " .. msg) end
end
local function same(got, want, msg) check(got == want, ("%s: %s, expected %s"):format(msg, got, want)) end

-- The badge rule: 60 below five badges, 80 below eight.  A move that
-- usually hits harder than its number counts by that power.
local USUAL = { ACROBATICS = 110, GYRO_BALL = 80 }
local function testRows()
  local seen, last = {}, 0
  for i, row in ipairs(Machines.ROWS) do
    local tm, id, badge = row[1], row[2], row[3]
    same(tm, 50 + i, id .. "'s number")
    check(records[id] and not seen[id], id .. " is a new move, once")
    seen[id] = true
    check(badge >= last, id .. "'s badge goes up")
    last = badge
    local cap = badge < 5 and 60 or badge < 8 and 80 or 999
    check((USUAL[id] or records[id].power) <= cap, id .. " respects the power of its badge")
    check(data[id], id .. " has learners")
  end
  same(#Machines.ROWS, 49, "TMs")
end

local function testRecords()
  local count = 0
  local refused = Machines.register({ items = { register = function(_, name, rec)
    count = count + 1
    same(rec.index, 700 + tonumber(name:match("%d+")), name .. "'s item number")
    check(rec.price >= 2000 and rec.price <= 5500, name .. "'s price")
    if name == "TM51" then return nil, "taken" end
    return rec
  end } }, Machines.collect(records), { pocket = "TM_HM" })
  same(count, 49, "records")
  same(table.concat(refused), "TM51 (taken)", "a refused one is reported")
end

-- Fairy or not, split or not: what the text says is asked when it is shown.
local function testDescriptions()
  local category, fairy = "special", true
  local env = {
    Patch = Patch,
    ItemsData = { toNumericId = function() end, description = function(id) return "item " .. id end },
    typeOf = function(rec) return rec.type == "FAIRY" and not fairy and "NORMAL" or rec.type end,
    category = function(move) return move == records.HEX.number and category or "status" end,
  }
  local set = Machines.collect(records)
  Machines.installDescriptions(env, set)
  local text = env.ItemsData.description
  same(text(763), "HEX\nGHOST  POWER 65\nSPECIAL", "a description")
  category = "physical"
  same(text(763), "HEX\nGHOST  POWER 65\nPHYSICAL", "the category it has now")
  check(text(784):find("\nFAIRY  ", 1, true), "Play Rough is Fairy")
  fairy = false
  check(text(784):find("\nNORMAL  ", 1, true), "and Normal without the type")
  same(text(200), "item 200", "other items keep theirs")
  for number in pairs(set) do
    local lines = 0
    for line in text(number):gmatch("[^\n]+") do
      lines = lines + 1
      check(#line <= 20, number .. "'s line fits: " .. line)
    end
    same(lines, 3, number .. "'s lines")
  end
end

local function testData()
  local moves = 0
  for move, names in pairs(data) do
    moves = moves + 1
    check(records[move], move .. " is a new move")
    for name in names:gmatch("%S+") do check(movesets.levels[name], move .. ": " .. name .. " is a species") end
  end
  same(moves, 62, "moves that can be taught")
end

local function newEnv(on)
  local env = {
    Patch = Patch, on = function() return on end,
    learners = { HEX = { [92] = true } },
    ItemsData = {
      toNumericId = function(id) return id == "TM63" and 763 or nil end,
      isTm = function(id) return id == 289 end,
      tmNumber = function(id) return id == 289 and 1 or nil end,
    },
    Pokemon = {
      moveFromTmItem = function(id) return id == 289 and 264 or nil end,
      canLearnTmItem = function(_, id) return id == 289 end,
    },
    Breeding = { eggMovesOf = function() return { 10 } end },
  }
  Machines.install(env, { [763] = { tm = 63, id = "HEX", move = 381, badge = 5, rec = records.HEX } })
  return env
end

local function testAnswers()
  local env = newEnv(true)
  local Items, Pokemon = env.ItemsData, env.Pokemon
  check(Items.isTm(763) and Items.isTm("TM63") and Items.isTm(289) and not Items.isTm(700), "what is a TM")
  same(Items.tmNumber(763), 63, "our number")
  same(Items.tmNumber(289), 1, "the game's number")
  same(Pokemon.moveFromTmItem(763), 381, "our move")
  same(Pokemon.moveFromTmItem(289), 264, "the game's move")
  check(Pokemon.canLearnTmItem(92, 763) and not Pokemon.canLearnTmItem(1, 763), "who learns ours")
  check(Pokemon.canLearnTmItem(1, 289), "who learns the game's")
  same(table.concat(env.Breeding.eggMovesOf(92), " "), "10 381", "an egg can take the father's TM move")
  same(table.concat(env.Breeding.eggMovesOf(1), " "), "10", "another species' egg can't")
  check(not newEnv(false).Pokemon.canLearnTmItem(92, 763), "NEW MOVES off: nobody learns it")
end

local function testPictures()
  local env = {
    Patch = Patch, ItemsData = { toNumericId = function() end }, PSYCHIC = 14,
    typeOf = function(rec) return rec.type end,
    Kanto = { iconImage = function(id) return id end },
    Hoenn = { drawItemIcon = function(id, x) return id, x end },
    Case = { loadDisc = function(t) return t < 18 and t or nil end },
  }
  Machines.installPictures(env, Machines.collect(records))
  same(env.Kanto.iconImage(763), 318, "a Ghost disc")
  same(env.Kanto.iconImage(200), 200, "other items keep theirs")
  same(select(2, env.Hoenn.drawItemIcon(782, 5)), 5, "the place is kept")
  same(env.Case.loadDisc(18), 14, "Fairy's disc")
end

local function testBag()
  local Items = { CAPACITY = { TM_CASE = 58, ITEMS = 42 } }
  Items.applyProfile = function() Items.CAPACITY.TM_CASE = 58 end
  Machines.installPocket({ ItemsData = Items, Patch = Patch })
  same(Items.CAPACITY.TM_CASE, 107, "a place for each new TM")
  Items.applyProfile()
  same(Items.CAPACITY.TM_CASE, 107, "and after the profile is taken up")
  same(Items.CAPACITY.ITEMS, 42, "the other pockets stay")
end

-- A bag of the engine's shape: rows kept until the pocket changes, a place
-- taken from by its number.
local function orderEnv(ids, sortById)
  local rows = {}
  for i, id in ipairs(ids) do rows[i] = { id = id } end
  local env = { Patch = Patch }
  env.ItemsData = {
    BAG_MODEL = { sortById = sortById }, isHm = function(id) return id >= 339 and id <= 346 end,
  }
  env.Bag = {
    listPocket = function() return rows end,
    removeSlot = function(_, _, index) return rows[index] and rows[index].id end,
  }
  Machines.installOrder(env)
  return env.Bag
end

local function testOrder()
  local function shown(bag, pocket)
    local ids = {}
    for i, row in ipairs(bag.listPocket({}, pocket)) do ids[i] = row.id end
    return table.concat(ids, " ")
  end
  local ids = { 289, 338, 339, 346, 751, 799 }
  local bag = orderEnv(ids, { TM_CASE = true })
  same(shown(bag, "TM_CASE"), "289 338 751 799 339 346", "TM51 follows TM50, HMs last")
  same(bag.listPocket({}, "TM_CASE"), bag.listPocket({}, "TM_CASE"), "the same rows while nothing changes")
  same(bag.removeSlot({}, "TM_CASE", 3), 751, "the place shown is the one taken from")
  same(bag.removeSlot({}, "TM_CASE", 5), 339, "an HM's too")
  same(bag.removeSlot({}, "TM_CASE", 9), nil, "no place, nothing taken")
  same(shown(bag, "ITEMS"), "289 338 339 346 751 799", "the other pockets stay")
  same(bag.removeSlot({}, "ITEMS", 3), 339, "and their places")
  local kanto = orderEnv({ 339, 289, 751 }, {})
  same(shown(kanto, "TM_CASE"), "339 289 751", "FireRed keeps its HMs first")
end

testRows(); testRecords(); testDescriptions(); testData(); testAnswers(); testPictures(); testBag(); testOrder()
print(("%d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
