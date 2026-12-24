-- Driver: the marts that sell the new TMs, in a real Gen 3 game
-- (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_moves/tests/drivers/tm_shops.lua
-- Talks to the clerk of every gym town with its badge missing and won, and
-- to the department store's TM clerks; buys one.  Pictures of a list in
-- POKEPORT_SHOT_DIR.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR")
local frlg = version == "firered" or version == "leafgreen"
local fails, checks, E = 0, 0, {}
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end

local TOWNS = frlg
  and { "PEWTER_CITY", "CERULEAN_CITY", "VERMILION_CITY", false,
    "FUCHSIA_CITY", "SAFFRON_CITY", "CINNABAR_ISLAND", "VIRIDIAN_CITY" }
  or { "RUSTBORO_CITY", "SLATEPORT_CITY", "MAUVILLE_CITY", "LAVARIDGE_TOWN",
    "PETALBURG_CITY", "FORTREE_CITY", "MOSSDEEP_CITY", "SOOTOPOLIS_CITY" }
local SOLD = { 3, 3, 2, 2, 8, 8, 7, 16 }
-- Map, and for each clerk: where to stand, facing, and new TMs sold.
local STORE = frlg and { "CELADON_CITY_DEPARTMENT_STORE_2F", { { 1, 6, 49 } } }
  or { "LILYCOVE_CITY_DEPARTMENT_STORE_4F", { { 7, 6, 44 }, { 9, 6, 5 } } }

local function load()
  E.Runtime, E.Objects = require("src.core.game3.runtime"), require("src.core.game3.objects")
  E.Warp, E.Space = require("src.core.game3.warp"), require("src.core.game3.scripting.space")
  E.Flags, E.Shop = require("src.core.game3.scripting.flags"), require("src.ui.game3.shop_menu")
  E.Bag, E.Marts = require("src.core.game3.bag"), require("src.core.game3.marts")
end

local function setBadges(keep)
  for i = 1, 8 do E.Flags.setFlag(E.Space.getStore(), nil, 0x81F + i, keep(i)) end
end

local function mapOf(place)
  for map in pairs(E.Space.bundle.events) do
    if map:match("^%u%u_(.+)$") == place then return map end
  end
end

local function go(game, map, x, y, facing)
  for _ = 1, 300 do if not E.Warp.isBusy() then break end U.wait(1) end
  E.Warp.request(E.Runtime._mod, game, map, x, y, facing, {})
  for _ = 1, 400 do
    U.wait(1)
    if E.Objects._mapId == map and not E.Warp.isBusy() then break end
  end
  U.wait(20)
end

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
    U.wait(6)
  end
end

local function idOf(item) return type(item) == "table" and (item.id or item[1]) or item end

-- How many new TMs a list has, and whether they are all at its end.
local function newTms(items)
  local count, last = 0, true
  for _, item in ipairs(items or {}) do
    local id = tonumber(idOf(item)) or 0
    if id >= 751 and id <= 799 then count = count + 1 elseif count > 0 and id > 0 then last = false end
  end
  return count, last
end

local function checkTowns(game)
  E.Flags.setVar(E.Space.getStore(), nil, "VAR_MAP_SCENE_VIRIDIAN_CITY_MART", 2)  -- Oak's parcel is long done
  for badge, town in ipairs(TOWNS) do
    local map = town and mapOf(town .. "_MART")
    if map then
      local x = frlg and 4 or 3
      setBadges(function(i) return i < badge end)
      go(game, map, x, 3, "left")
      local before = newTms(talk(game))
      leave(game)
      setBadges(function(i) return i <= badge end)
      local items = talk(game)
      local count, last = newTms(items)
      check(items and before == 0 and count == SOLD[badge] and last,
        ("%s: %d before its leader, %d after, at the end"):format(map, before, count))
      leave(game)
    end
  end
end

local function buyOne(game)
  local items = E.Shop._items
  U.tap(game, "a")
  U.wait(90)
  for _ = 1, #items - 1 do U.tap(game, "down"); U.wait(6) end
  U.wait(20)
  if dir then U.still(game, ("%s/%s_tm_shops_list.png"):format(dir, version)) end
  local id = tonumber(idOf(items[#items]))
  for _ = 1, 8 do
    U.tap(game, "a")
    U.wait(40)
    if E.Bag.has(E.Runtime.getSession().bag, id, 1) then break end
  end
  check(E.Bag.has(E.Runtime.getSession().bag, id, 1), "bought item " .. id)
end

local function checkStore(game)
  local map = mapOf(STORE[1])
  setBadges(function() return true end)
  E.Runtime.getSession().money = 50000
  for i, clerk in ipairs(STORE[2]) do
    if frlg then
      go(game, map, clerk[1] + 2, clerk[2], "left")
    else
      go(game, map, clerk[1], clerk[2] - 2, "down")
    end
    local count, last = newTms(talk(game))
    check(count == clerk[3] and last, ("%s, clerk %d: %d new TMs"):format(map, i, count))
    if i == 1 and E.Shop.open then buyOne(game) end
    leave(game)
  end
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  load()
  local ok, err = pcall(function() checkTowns(game); checkStore(game) end)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
