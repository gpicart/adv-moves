-- The second clerk (src/Shops.lua) and the bag without a limit
-- (src/BagSpace.lua) on stand-in engine modules.  Real marts are the
-- driver's job (tests/drivers/shops.lua).
package.path = "./?.lua;" .. package.path
local Shops = require("adv_items.src.Shops")
local BagSpace = require("adv_items.src.BagSpace")
local Patch = require("adv_items.src.shared.Patch")

local failures, checks = 0, 0
local function same(got, want, msg)
  checks = checks + 1
  if got == want then return end
  failures = failures + 1
  print(("FAIL %s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

local function clerk(script)
  return { x = 1, y = 3, movementType = 10, graphicsId = 83, elevation = 3, scriptKey = script, region = "kanto" }
end

local function world()
  local w = { badges = 3, customer = nil }
  w.bundle = {
    events = {
      AA_PARCEL_MART = { objects = { clerk("parcel") } },
      BB_TOWN_MART = { objects = { { x = 5, y = 5 }, clerk("plain") } },
      CC_FRONTIER_MART = { objects = { clerk("plain") } },
      DD_TOWN_HOUSE = { objects = { clerk("plain") } },
    },
    scripts = {
      parcel = { { op = "lock" }, { op = "goto_if" }, { op = "pokemart", 7 }, { op = "end" } },
      plain = { { op = "goto_if" }, { op = "lock" }, { op = "message", "hi" },
        { op = "pokemart", 9, items = 9, ptr = 9 }, { op = "release" }, { op = "end" } },
    },
  }
  w.Objects = { runtimeByMap = {}, at = function(x, y)
    local c = w.customer
    return c and c.cellX == x and c.cellY == y and c or nil
  end }
  function w.Objects.addRuntimeObject(map, def, owner)
    def.owner, def.id = owner, 1
    w.Objects.runtimeByMap[map] = { def }
  end
  function w.Objects.removeRuntimeObject(id) w.removed = id end
  w.env = { Objects = w.Objects, Patch = Patch, CELL = 16, stock = { 700 },
    Marts = { itemsFor = function(key) return { key } end },
    bundle = function() return w.bundle end, badges = function() return w.badges end,
    playerAt = function() return false end }
  return w
end

local function testClerk()
  local w = world()
  Shops.refresh(w.env, "BB_TOWN_MART")
  local def = w.Objects.runtimeByMap.BB_TOWN_MART[1]
  same(def.x .. "," .. def.y, "1,2", "stands above the clerk")
  same(def.scriptKey, Shops.KEY, "has our script")
  same(def.graphicsId .. def.region, "83kanto", "dressed as the clerk, of the same region")
  local rows = w.bundle.scripts[Shops.KEY]
  same(#rows, 5, "script starts at its lock, no jumps")
  same(rows[3][1], Shops.KEY, "script opens our list")
  same(w.bundle.scripts.plain[4][1], 9, "the clerk's own script is as it was")
  Shops.refresh(w.env, "BB_TOWN_MART")
  same(w.Objects.runtimeByMap.BB_TOWN_MART[1], def, "not added twice")
  w.badges = 2
  Shops.refresh(w.env, "BB_TOWN_MART")
  same(w.removed, 1, "gone in a game with two badges")
end

local function testWhere()
  local w = world()
  for _, map in ipairs({ "CC_FRONTIER_MART", "DD_TOWN_HOUSE", "NOWHERE_MART" }) do
    Shops.refresh(w.env, map)
    same(w.Objects.runtimeByMap[map], nil, map .. ": no clerk")
  end
  w.badges = 2
  Shops.refresh(w.env, "BB_TOWN_MART")
  same(w.Objects.runtimeByMap.BB_TOWN_MART, nil, "two badges: no clerk")
end

local function testCustomer()
  local w = world()
  w.customer = { cellX = 3, cellY = 2, px = 48, def = { movementType = 8 } }
  Shops.refresh(w.env, "BB_TOWN_MART")
  same(w.customer.cellX .. "," .. w.customer.px, "4,64", "a customer who stands still makes room")
  w.customer = { cellX = 3, cellY = 2, px = 48, def = { movementType = 2 } }
  Shops.refresh(w.env, "BB_TOWN_MART")
  same(w.customer.cellX, 3, "one who walks is left alone")
end

local function testList()
  local w, handlers = world(), {}
  Shops.install(w.env, { on = function(_, name, fn) handlers[name] = fn end })
  same(w.env.Marts.itemsFor(Shops.KEY)[1], 700, "our list for our key")
  same(w.env.Marts.itemsFor(9)[1], 9, "other lists untouched")
  handlers["map.entered"]({ mapId = "BB_TOWN_MART" })
  same(#w.Objects.runtimeByMap.BB_TOWN_MART, 1, "comes on entering")
  local function count(list, id)
    local n = 0
    for _, v in ipairs(list) do if v == id then n = n + 1 end end
    return n
  end
  same(count(Shops.stock({ 700, 710 }, true), 710), 1, "Fairy Feather once with FAIRY")
  same(count(Shops.stock({ 700, 710 }, false), 710), 0, "no Fairy Feather without FAIRY")
  same(#Shops.stock({ 700, 710 }, true), 2 + 3 + 17 + 7, "size of the list")
end

local function testPrices()
  local patched = {}
  local rows = { CHOICE_BAND = { index = 186 }, CHARCOAL = { index = 215 }, POTION = { index = 13 } }
  local items = { each = function() return pairs(rows) end,
    patch = function(_, id, row) patched[id] = row.price end }
  local missing = Shops.setPrices({ items = items })
  same(patched.CHOICE_BAND, 4000, "Choice Band's price")
  same(patched.CHARCOAL, 1000, "Charcoal's price")
  same(patched.POTION, nil, "Potion's price is the game's")
  same(#missing, 18, "names what the game lacks")
end

local function testBag()
  local ItemsData = { CAPACITY = { ITEMS = 20 } }
  function ItemsData.applyProfile() ItemsData.CAPACITY.ITEMS, ItemsData.CAPACITY.BALLS = 42, 13 return "bag" end
  BagSpace.install(ItemsData, Patch)
  same(ItemsData.CAPACITY.ITEMS, BagSpace.PLACES, "open at once")
  same(ItemsData.applyProfile(), "bag", "passes the engine's answer on")
  same(ItemsData.CAPACITY.BALLS, BagSpace.PLACES, "open after a game's profile")
end

testClerk()
testWhere()
testCustomer()
testList()
testPrices()
testBag()
print(("shops_test: %d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
