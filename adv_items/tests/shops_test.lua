-- The second clerk (src/Shops.lua, ShopStock, ShopScript, ClerkLook) and the bag without a limit
-- (src/BagSpace.lua) on stand-in engine modules.  Real marts are the
-- driver's job (tests/drivers/shops.lua).
package.path = "./?.lua;" .. package.path
local Shops = require("adv_items.src.Shops")
local Stock = require("adv_items.src.ShopStock")
local Script = require("adv_items.src.ShopScript")
local Look = require("adv_items.src.ClerkLook")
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
    text = {},
    scripts = {
      parcel = { { op = "lock" }, { op = "goto_if" }, { op = "pokemart", 7 }, { op = "end" } },
      plain = { { op = "goto_if" }, { op = "lock" }, { op = "message", "hi" },
        { op = "pokemart", 9, items = 9, ptr = 9 },
        { op = "loadword", 0, "bye" }, { op = "callstd", 4 }, { op = "release" }, { op = "end" } },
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
  w.OwSprites = { get = function(id) return id end, prefetch = function(id) return id end,
    setObjectPalette = function(id) w.painted = id end }
  w.Space = { resolveObjectGraphicsId = function() return 16 end }
  w.env = { Objects = w.Objects, Patch = Patch, CELL = 16, Multichoice = { LISTS = {} },
    OwSprites = w.OwSprites, Space = w.Space, Stock = Stock, Script = Script, Look = Look, fairy = true,
    Marts = { itemsFor = function(key) return { key } end },
    toText = function(text) return { text } end,
    bundle = function() return w.bundle end, badges = function() return w.badges end,
    isChampion = function() return w.champion == true end,
    playerAt = function() return false end }
  return w
end

local function testClerk()
  local w = world()
  Shops.refresh(w.env, "BB_TOWN_MART")
  local def = w.Objects.runtimeByMap.BB_TOWN_MART[1]
  same(def.x .. "," .. def.y, "1,2", "stands above the clerk")
  same(def.scriptKey, Script.KEY, "has our script")
  same(def.graphicsId - Look.FIRST .. def.region, "83kanto", "dressed as the clerk, of the same region")
  same(w.painted, def.graphicsId, "in our colours")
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

local function opsOf(rows)
  local ops = {}
  for i, row in ipairs(rows) do ops[i] = row.op end
  return table.concat(ops, " ")
end

local function testScript()
  local w = world()
  Shops.refresh(w.env, "BB_TOWN_MART")
  local scripts = w.bundle.scripts
  same(opsOf(scripts[Script.KEY]), "lock message goto", "greets as the game's clerk, then the question")
  local menu = scripts[scripts[Script.KEY][3].target]
  same(opsOf(menu), "multichoice" .. (" compare_var_to_value goto_if"):rep(4) .. " loadword callstd release end",
    "four lists, then goodbye")
  same(table.concat(w.env.Multichoice.LISTS[menu[1][3]].labels, ","),
    "BATTLE ITEMS,TYPE ITEMS,BERRIES,POKé BALLS,CANCEL", "the menu")
  for i = 1, 4 do
    same(menu[2 * i].value, i - 1, "answer " .. i)
    local list = scripts[menu[2 * i + 1].target]
    same(list[1][1], Script.listKey(i), "opens list " .. i)
    same(scripts[list[#list].target], menu, "and asks again")
    same(w.bundle.text[list[2].ptr][1], "Anything else?", "in few words")
  end
  same(Script.write(w.bundle, scripts.parcel, 4, w.env.toText), false, "not a script with conditions")
end

-- The clerk lent to a mod with a place of its own for them.
local function testElsewhere()
  local w = world()
  local lent = Shops.install(w.env, { on = function() end })
  same(lent.isOn(), true, "there is one")
  same(lent.missing(), 0, "three badges are enough")
  w.badges = 1
  same(lent.missing(), 2, "with one, two to go")
  same(lent.script(), Script.KEY, "their script")
  same(w.bundle.scripts[Script.KEY] ~= nil and w.env.Multichoice.LISTS[Script.MENU] ~= nil, true, "with its menu")
  same(next(w.Objects.runtimeByMap), nil, "nobody is put anywhere")
end

local function testLook()
  local w = world()
  Look.install(w.env)
  same(w.OwSprites.get(Look.FIRST + 68), 68, "our number is the clerk's picture")
  same(w.OwSprites.get(68), 68, "the clerk's own stays")
  same(w.Space.resolveObjectGraphicsId({ graphicsId = Look.FIRST + 68 }), Look.FIRST + 68, "not taken for a stock one")
  same(w.Space.resolveObjectGraphicsId({ graphicsId = 68 }), 16, "others as the engine says")
end

local function testList()
  local w, handlers = world(), {}
  Shops.install(w.env, { on = function(_, name, fn) handlers[name] = fn end })
  same(w.env.Marts.itemsFor(Script.listKey(1))[1], 700, "our list for our key")
  same(#w.env.Marts.itemsFor(Script.listKey(3)), 1, "one Berry with three badges")
  w.badges = 7
  same(#w.env.Marts.itemsFor(Script.listKey(3)), 22, "all of them with seven, in the same game")
  same(w.env.Marts.itemsFor(9)[1], 9, "other lists untouched")
  handlers["map.entered"]({ mapId = "BB_TOWN_MART" })
  same(#w.Objects.runtimeByMap.BB_TOWN_MART, 1, "comes on entering")
end

-- Each count as in the plan's table.
local function testBadges()
  local function total(badges, fairy, champion)
    local n, seen = 0, {}
    for i in ipairs(Stock.LISTS) do
      for _, item in ipairs(Stock.items(i, badges, fairy, champion)) do
        n = n + 1
        same(seen[item], nil, item .. " once")
        seen[item] = true
      end
    end
    return n, seen
  end
  for badges, want in pairs({ [3] = 36, [4] = 43, [5] = 62, [6] = 72, [7] = 79, [8] = 79, [24] = 79 }) do
    same(total(badges, true), want, badges .. " badges")
  end
  same(total(0, true, true) + total(8, true, true), 0 + 80 + total(0, true, true), "Ability Patch after a League")
  local n, seen = total(8, false)
  same(n, 77, "without FAIRY, two less")
  same(seen[710] or seen[740], nil, "Fairy Feather and Roseli Berry")
  local _, all = total(8, true)
  for _, row in ipairs(require("adv_items.src.Items").ROWS) do same(all[row[2]], true, row[1] .. " is on sale") end
  for _, ball in ipairs(require("adv_items.src.Balls").ROWS) do
    same(all[ball.number], true, ball.id .. " is on sale")
  end
  local function balls(badges) return table.concat(Stock.items(4, badges, true), " "):match("12 ?(.*)") end
  same(balls(3), "742 743", "Dusk and Heal Ball with three")
  same(balls(5), "741 742 743", "Quick Ball with five")
  same(balls(6), "741 742 743 744", "Dream Ball with six")
end

local function testPrices()
  local patched = {}
  local rows = { CHOICE_BAND = { index = 186 }, CHARCOAL = { index = 215 }, POTION = { index = 13 },
    LUM_BERRY = { index = 141 }, WHITE_HERB = { index = 180 } }
  local items = { each = function() return pairs(rows) end,
    patch = function(_, id, row) patched[id] = row.price end }
  local missing = Stock.setPrices({ items = items })
  same(patched.CHOICE_BAND, 4000, "Choice Band's price")
  same(patched.CHARCOAL, 1000, "Charcoal's price")
  same(patched.WHITE_HERB, 1000, "White Herb's price")
  same(patched.LUM_BERRY, 200, "Lum Berry's price")
  same(patched.POTION, nil, "Potion's price is the game's")
  same(#missing, 22, "names what the game lacks")
end

local function testBag()
  local ItemsData = { CAPACITY = { ITEMS = 20 } }
  function ItemsData.applyProfile() ItemsData.CAPACITY.ITEMS, ItemsData.CAPACITY.BALLS = 42, 13 return "bag" end
  BagSpace.install(ItemsData, Patch)
  same(ItemsData.CAPACITY.ITEMS, BagSpace.PLACES, "open at once")
  same(ItemsData.applyProfile(), "bag", "passes the engine's answer on")
  same(ItemsData.CAPACITY.BALLS, BagSpace.PLACES, "open after a game's profile")
end

testElsewhere()
testClerk()
testWhere()
testCustomer()
testScript()
testLook()
testList()
testBadges()
testPrices()
testBag()
print(("shops_test: %d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
