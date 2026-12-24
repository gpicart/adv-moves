-- Driver: the second clerk and the bag without a limit in a real Gen 3 game
-- (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_moves/tests/drivers/shops.lua
-- Every town mart: no new clerk with two badges, one with three, who opens
-- a shop with our list across the register; the old clerk keeps theirs.
-- Buys an item, fills a pocket past the game's size, saves.  Pictures of
-- one mart and its shop in POKEPORT_SHOT_DIR.  ADV_PHASE=2 (after a first
-- run) continues that save and looks at the bag.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR")
local again = os.getenv("ADV_PHASE") == "2"
local fails, checks, E = 0, 0, {}
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end

local function load()
  E.Runtime, E.Objects = require("src.core.game3.runtime"), require("src.core.game3.objects")
  E.Warp, E.Space = require("src.core.game3.warp"), require("src.core.game3.scripting.space")
  E.Flags, E.Shop = require("src.core.game3.scripting.flags"), require("src.ui.game3.shop_menu")
  E.Bag, E.Items = require("src.core.game3.bag"), require("src.core.game3.items_data")
end

local function badges(n)
  for i = 0, 7 do E.Flags.setFlag(E.Space.getStore(), nil, 0x820 + i, i < n) end
end

local function go(game, map, x, y)
  for _ = 1, 300 do if not E.Warp.isBusy() then break end U.wait(1) end
  E.Warp.request(E.Runtime._mod, game, map, x, y, "left", {})
  for _ = 1, 400 do
    U.wait(1)
    if E.Objects._mapId == map and not E.Warp.isBusy() then break end
  end
  U.wait(30)
end

local function ourClerk(map)
  local defs = E.Objects.runtimeByMap[map] or {}
  return #defs == 1 and defs[1] or nil
end

-- Talks to whoever is in front until a shop opens; returns its items.
local function talk(game)
  for _ = 1, 12 do
    U.tap(game, "a")
    U.wait(20)
    if E.Shop.open then break end
  end
  return E.Shop.open and E.Shop._items or nil
end

local function leave(game)
  for _ = 1, 25 do
    if E.Shop.open then E.Shop.close() end
    U.tap(game, "b")
    U.wait(8)
  end
end

local function marts(Shops)
  local list = {}
  for map in pairs(E.Space.bundle.events) do
    local clerk = not map:find("UNUSED") and Shops.clerkOf(map, E.Space.bundle.events)
    if clerk then list[#list + 1] = { map = map, x = clerk.x, y = clerk.y } end
  end
  table.sort(list, function(a, b) return a.map < b.map end)
  return list
end

local function checkMarts(game, Shops)
  local list = marts(Shops)
  check(#list == ((version == "firered" or version == "leafgreen") and 12 or 11), #list .. " town marts")
  E.Flags.setVar(E.Space.getStore(), nil, "VAR_MAP_SCENE_VIRIDIAN_CITY_MART", 2)  -- Oak's parcel is long done
  badges(2)
  go(game, list[#list].map, list[1].x + 2, 5)
  check(ourClerk(list[#list].map) == nil, "two badges: no new clerk")
  badges(3)
  for i, mart in ipairs(list) do
    go(game, mart.map, mart.x + 2, 5)
    if i == #list or i == 1 then U.shot(game, ("%s/%s_shops_mart%d.png"):format(dir, version, i)) end
    local free = E.Objects.at(mart.x + 2, mart.y - 1)
    check(ourClerk(mart.map) and not (free and free.def.movementType >= 7 and free.def.movementType <= 10),
      mart.map .. ": the new clerk, with room to talk")
    go(game, mart.map, mart.x + 2, mart.y - 1)
    local items = talk(game)
    check(items and items[1] == 700, mart.map .. ": sells our list")
    if i == 1 and items then
      U.tap(game, "a")
      U.wait(90)
      U.shot(game, ("%s/%s_shops_list.png"):format(dir, version))
    end
    leave(game)
    E.Shop.close()
  end
  go(game, list[2].map, list[2].x + 2, list[2].y)
  local items = talk(game)
  check(items and items[1] ~= 700, "the clerk who was there sells their own")
  leave(game)
  return list
end

local function checkPrices()
  local function price(id) return E.Items.info(id).price end
  check(price(186) == 4000 and price(200) == 4000 and price(219) == 4000, "Choice Band, Leftovers, Shell Bell: 4,000")
  check(price(215) == 1000 and price(199) == 1000, "Charcoal, Metal Coat: 1,000")
  check(price(8) == 1000 and price(12) == 200, "Nest Ball 1,000 and Premier Ball 200, as in the game")
  check(price(4) == 200 and price(187) ~= 4000, "other items keep theirs")
end

local function fillBag()
  local bag, added, refused = E.Runtime.getSession().bag, 0, 0
  for id = 1, 720 do
    local info = E.Items.info(id)
    if info and info.pocket == "ITEMS" and info.name and not info.name:find("%?") then
      if E.Bag.add(bag, id, 1) then added = added + 1 else refused = refused + 1 end
    end
  end
  check(refused == 0 and #bag.pockets.ITEMS >= 140, ("%d different items in one pocket"):format(#bag.pockets.ITEMS))
  return #bag.pockets.ITEMS
end

local function first(game)
  local Shops = assert(game.mods.exports.adv_moves, "adv_moves did not load").Shops
  checkPrices()
  local list = checkMarts(game, Shops)
  go(game, list[1].map, list[1].x + 2, 5)
  fillBag()
  check(game:saveGame(), "saved inside a mart")
  U.wait(60)
end

local function second()
  check(#E.Runtime.getSession().bag.pockets.ITEMS >= 140, "the bag is whole after continuing")
  check(ourClerk(E.Objects._mapId) ~= nil, "the new clerk is there after continuing: " .. tostring(E.Objects._mapId))
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction(again and { action = "continue" } or { action = "new_game", name = "ADV" })
  U.wait(240)
  load()
  local ok, err = pcall(again and second or first, game)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
