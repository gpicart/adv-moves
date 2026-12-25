-- Driver: the pack inside A Tale Across the Sea, where Kanto is played in
-- Emerald (tools/driver.sh).
--   EMERALD_ROM=<path> tools/driver.sh shared/tests/drivers/regions.lua \
--     ../adv-across-the-sea/adv_across_the_sea
-- FireRed has to be imported in the same identity already.  Talks to the
-- clerk of every gym town of both regions with the other region's badges, and
-- then with the town's; to Celadon's; to the second clerk and to the five
-- tutors in Kanto; and checks that the tutors of both regions teach again.
-- Pictures in POKEPORT_SHOT_DIR.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local dir = os.getenv("POKEPORT_SHOT_DIR")
local fails, checks, E, G = 0, 0, {}, nil
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. msg)
  return cond
end

-- Each region's towns by badge, where its clerk is talked to from, and the
-- new TMs of each badge.
local TOWNS = {
  kanto = { x = 4, "FR_PEWTER_CITY", "FR_CERULEAN_CITY", "FR_VERMILION_CITY", false,
    "FR_FUCHSIA_CITY", "FR_SAFFRON_CITY", "FR_CINNABAR_ISLAND", "FR_VIRIDIAN_CITY" },
  hoenn = { x = 3, "EM_RUSTBORO_CITY", "EM_SLATEPORT_CITY", "EM_MAUVILLE_CITY", "EM_LAVARIDGE_TOWN",
    "EM_PETALBURG_CITY", "EM_FORTREE_CITY", "EM_MOSSDEEP_CITY", "EM_SOOTOPOLIS_CITY" },
}
local SOLD = { 3, 3, 2, 2, 8, 8, 7, 16 }
local TUTORS = { "FR_LAVENDER_TOWN_POKEMON_CENTER_1F", "FR_FUCHSIA_CITY_POKEMON_CENTER_1F",
  "FR_SAFFRON_CITY_POKEMON_CENTER_1F", "FR_VIRIDIAN_CITY_POKEMON_CENTER_1F", "FR_INDIGO_PLATEAU_POKEMON_CENTER_1F" }

local function load()
  E.Runtime, E.Objects = require("src.core.game3.runtime"), require("src.core.game3.objects")
  E.Warp, E.Space = require("src.core.game3.warp"), require("src.core.game3.scripting.space")
  E.Flags, E.Shop = require("src.core.game3.scripting.flags"), require("src.ui.game3.shop_menu")
  E.Choice, E.Constants = require("src.ui.game3.choice"), require("src.core.game3.constants")
  for _, row in ipairs(G.mods.exports.adv_across_the_sea.regions()) do E[row.id] = row end
end

local function badges(region, keep)
  for i = 1, 8 do region.setBadge(i, keep(i)) end
end
local function none() return false end
local function all() return true end

local function go(map, x, y, facing)
  U.wait(30)
  E.Warp.request(E.Runtime._mod, G, map, x, y, facing, {})
  for _ = 1, 400 do
    U.wait(1)
    if E.Objects._mapId == map and not E.Warp.isBusy() then break end
  end
  U.wait(30)
end

local function talk()
  for _ = 1, 12 do
    U.tap(G, "a")
    U.wait(20)
    if E.Shop.open then return E.Shop._items end
  end
end

local function leave()
  for _ = 1, 25 do
    if E.Shop.open then E.Shop.close() end
    U.tap(G, "b")
    U.wait(6)
  end
end

local function shot(name) if dir then U.still(G, ("%s/regions_%s.png"):format(dir, name)) end end

local function count(items, first, last)
  local n = 0
  for _, item in ipairs(items or {}) do
    local id = tonumber(type(item) == "table" and (item.id or item[1]) or item) or 0
    if id >= first and id <= last then n = n + 1 end
  end
  return n
end

local function towns(id, other)
  local region, list = E[id], TOWNS[id]
  for badge, town in ipairs(list) do
    if town then
      badges(other, all)
      badges(region, function(i) return i < badge end)
      go(town .. "_MART", list.x, 3, "left")
      local before = count(talk(), 751, 799)
      leave()
      badges(region, function(i) return i <= badge end)
      badges(other, none)
      local after = count(talk(), 751, 799)
      check(before == 0 and after == SOLD[badge],
        ("%s: %d new TMs with the other region's badges, %d with its own"):format(town, before, after))
      leave()
    end
  end
end

-- A person of ours on the map, by its owner.
local function ours(map, owner)
  for _, def in ipairs(E.Objects.runtimeByMap[map] or {}) do
    if def.owner == owner then return def end
  end
end

local function store()
  badges(E.hoenn, function(i) return i <= 2 end)
  badges(E.kanto, function(i) return i <= 1 end)
  go("FR_CELADON_CITY_DEPARTMENT_STORE_2F", 3, 6, "left")
  local sold = count(talk(), 751, 799)
  check(sold == 8, "Celadon's store with two badges of Hoenn and one of Kanto: " .. sold)
  leave()
  go("FR_PEWTER_CITY_MART", 4, 2, "left")
  shot("clerk")
  local clerk = ours("FR_PEWTER_CITY_MART", "adv_items")
  check(clerk and E.Space.resolveObjectGraphicsId(clerk) == E.kanto.sprite("OBJ_EVENT_GFX_CLERK"),
    "Pewter's second clerk wears Kanto's clothes")
  check(count(talk(), 700, 712) > 5, "and the second clerk is in Pewter")
  leave()
end


local function tutors()
  badges(E.hoenn, all)
  badges(E.kanto, none)
  for i, map in ipairs(TUTORS) do
    go(map, 8, 6, "up")
    local def = ours(map, "adv_movesets.tutors")
    if check(def, map .. ": the tutor is there") then
      go(map, def.x, def.y + 1, "up")
      for _ = 1, 12 do
        if E.Choice.isOpen() then break end
        U.tap(G, "a")
        U.wait(20)
      end
      check(E.Choice.isOpen(), map .. ": and offers their moves")
      shot("tutor" .. i)
      leave()
    end
  end
end

local function again()
  local pairsOf = { { E.kanto, "FLAG_TUTOR_MEGA_KICK" }, { E.kanto, "FLAG_LEARNED_ALL_MOVES_AT_CAPE_BRINK" },
    { E.hoenn, "FLAG_MOVE_TUTOR_TAUGHT_ROLLOUT" } }
  local space = E.Space.getStore()
  for _, row in ipairs(pairsOf) do
    local id = row[1].flag(row[2])
    E.Flags.setFlag(space, nil, id, true)
    check(E.Flags.getFlag(space, nil, id) ~= true and space.flags[id] == true, row[2] .. ": teaches again, and is kept")
  end
  E.kanto.setBadge(1)
  check(E.kanto.hasBadge(1), "other flags read as they are")
end

return function(game)
  G = game
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  load()
  local ok, err = xpcall(function()
    -- Oak's parcel is long done.
    E.Flags.setVar(E.Space.getStore(), nil, E.kanto.var("VAR_MAP_SCENE_VIRIDIAN_CITY_MART"), 2)
    towns("kanto", E.hoenn)
    towns("hoenn", E.kanto)
    store()
    tutors()
    again()
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("regions: %d/%d checks passed"):format(checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
