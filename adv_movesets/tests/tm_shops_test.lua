-- What the marts add for the new TMs (src/TmShops.lua) on stand-in engine
-- modules.  Real marts are the driver's job (tests/drivers/tm_shops.lua).
package.path = "./?.lua;" .. package.path
local function load(name) return require("adv_movesets.src." .. name) end
local TmShops, Machines, Patch = load("TmShops"), load("Machines"), load("shared.Patch")
local set = Machines.collect(load("NewMoves").collect(load).records)

local failures, checks = 0, 0
local function same(got, want, msg)
  checks = checks + 1
  if got == want then return end
  failures = failures + 1
  print(("FAIL %s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

-- `won` lists the badges the player has.
local function newEnv(won)
  local has = {}
  for _, n in ipairs(won) do has[n] = true end
  return { set = set, badges = function() return #won end, hasBadge = function(n) return has[n] == true end,
    isTm = function(id) return id >= 289 and id <= 338 end,
    powerOf = function(id) return id == 326 and 120 or id == 319 and 75 or 0 end }
end

local function count(won, map, items)
  return #TmShops.extra(newEnv(won), map, items or { 4, 13 })
end

local function testTowns()
  same(count({}, "EM_RUSTBORO_CITY_MART"), 0, "Rustboro before Roxanne")
  local first = TmShops.extra(newEnv({ 1 }), "EM_RUSTBORO_CITY_MART", {})
  same(table.concat(first, " "), "751 752 753", "Rustboro after her")
  same(count({ 1 }, "FR_PEWTER_CITY_MART"), 3, "Pewter")
  same(count({ 1, 3 }, "FR_CERULEAN_CITY_MART"), 0, "another town's badge does not count")
  same(count({ 1, 2, 3, 5 }, "FR_FUCHSIA_CITY_MART"), 0, "Koga beaten as the fourth: too strong yet")
  same(count({ 1, 2, 3, 4, 5 }, "FR_FUCHSIA_CITY_MART"), 8, "Koga beaten as the fifth")
  same(count({ 1, 2, 3, 4, 5, 6, 7, 8 }, "RU_SOOTOPOLIS_CITY_MART"), 16, "Sootopolis")
  same(count({ 1 }, "JO_VIOLET_MART"), 3, "Violet, in Johto")
  same(count({ 1, 2, 3, 4, 5 }, "JO_CIANWOOD_PHARMACY"), 8, "Cianwood, whose shop is a pharmacy")
  same(count({ 1, 2, 3 }, "JO_CHERRYGROVE_MART"), 0, "Cherrygrove has no gym")
  same(count({ 1, 2, 3 }, "EM_OLDALE_TOWN_MART"), 0, "a town without a gym")
  same(count({ 1, 2, 3 }, "EM_BATTLE_FRONTIER_MART"), 0, "the Frontier")
end

local function testStores()
  local all = { 1, 2, 3, 4, 5, 6, 7, 8 }
  local lilycove, celadon = "EM_LILYCOVE_CITY_DEPARTMENT_STORE_4F", "FR_CELADON_CITY_DEPARTMENT_STORE_2F"
  same(count(all, lilycove, { 326 }) + count(all, lilycove, { 305 }), 49, "Lilycove's two clerks sell every TM")
  same(count(all, lilycove, { 305 }), 5, "one of them those that do not attack")
  same(count(all, celadon, { 293, 319 }), 49, "Celadon's one sells every TM")
  same(count(all, celadon, { 3, 22 }), 0, "a clerk without TMs gets none")
  same(count(all, "JO_GOLDENROD_STORE_5F", { 293, 319 }), 49, "Goldenrod's one too")
  same(count(all, "JO_GOLDENROD_STORE_2F", { 3, 22 }), 0, "but not on another floor")
  same(count({ 1, 2, 4 }, celadon, { 293, 319 }), 8, "three badges: the TMs of the first three")
end

-- Two regions: `own` lists the badges of the one the player is in, `most` is
-- the most they have in one.
local function countWith(own, most, map, items)
  local env = newEnv(own)
  env.badges = function() return most end
  return #TmShops.extra(env, map, items or {})
end

local function testRegions()
  local celadon = "FR_CELADON_CITY_DEPARTMENT_STORE_2F"
  same(countWith({}, 8, celadon, { 293, 319 }), 49, "eight badges elsewhere: the store sells every TM")
  same(countWith({ 1, 2, 3, 4 }, 4, celadon, { 293, 319 }), 10, "four here and four elsewhere: those of the first four")
  same(countWith({ 5 }, 8, "FR_FUCHSIA_CITY_MART"), 8, "Koga beaten first, with eight elsewhere")
  same(countWith({ 1, 2, 3, 5 }, 4, "FR_FUCHSIA_CITY_MART"), 0, "as the fourth, with four elsewhere: too strong yet")
  same(countWith({}, 8, "FR_PEWTER_CITY_MART"), 0, "a town still asks for its own leader")
end

-- Every TM has a town in each region, in the rule of its badge.
local function testAllSold()
  local all = newEnv({ 1, 2, 3, 4, 5, 6, 7, 8 })
  local hoenn = { RUSTBORO_CITY_MART = 1, SLATEPORT_CITY_MART = 1, MAUVILLE_CITY_MART = 1, LAVARIDGE_TOWN_MART = 1,
    PETALBURG_CITY_MART = 1, FORTREE_CITY_MART = 1, MOSSDEEP_CITY_MART = 1, SOOTOPOLIS_CITY_MART = 1 }
  local johto = { VIOLET_MART = 1, AZALEA_MART = 1, ECRUTEAK_MART = 1, CIANWOOD_PHARMACY = 1, OLIVINE_MART = 1,
    MAHOGANY_SHOP = 1, BLACKTHORN_MART = 1 }
  local sold = { hoenn = 0, kanto = 0, johto = 0 }
  for place in pairs(TmShops.TOWNS) do
    local region = hoenn[place] and "hoenn" or johto[place] and "johto" or "kanto"
    sold[region] = sold[region] + #TmShops.extra(all, "XX_" .. place, {})
  end
  same(sold.hoenn, 49, "sold in Hoenn's towns")
  same(sold.kanto, 47, "sold in Kanto's (the other two in Celadon's store)")
  same(sold.johto, 47, "sold in Johto's (the other two in Goldenrod's store)")
end

local function testInstall()
  local env = newEnv({ 1 })
  local own, on, map = { 4, 13 }, true, "EM_RUSTBORO_CITY_MART"
  env.Marts = { itemsFor = function(key) if key ~= "none" then return own, "entry" end end }
  env.Patch = Patch
  env.on, env.currentMap = function() return on end, function() return map end
  TmShops.install(env)
  local items, entry = env.Marts.itemsFor("a")
  same(table.concat(items, " "), "4 13 751 752 753", "at the end of the clerk's list")
  same(entry, "entry", "the rest of the answer is kept")
  same(#own, 2, "the game's list is not changed")
  same(env.Marts.itemsFor("none"), nil, "no list, no TMs")
  on = false
  same(#env.Marts.itemsFor("a"), 2, "NEW MOVES off: none")
end

-- The clerk of nothing but the new TMs, for a mod with a place for them.
local function testElsewhere()
  local env, bundle, on = newEnv({}), { text = {}, scripts = {} }, true
  env.Marts, env.Patch = { itemsFor = function() end }, Patch
  env.on, env.currentMap = function() return on end, function() return "FR_CELADON_HOME" end
  env.toText, env.bundle = function(s) return s end, function() return bundle end
  local clerk = TmShops.install(env)
  same(clerk.missing(), 1, "no badge, nothing to sell")
  same(#env.Marts.itemsFor(TmShops.KEY), 0, "an empty list")
  env.badges = function() return 1 end
  same(clerk.missing(), 0, "with the first badge there is")
  same(table.concat(env.Marts.itemsFor(TmShops.KEY), " "), "751 752 753", "the first ones")
  env.badges = function() return 8 end
  same(#env.Marts.itemsFor(TmShops.KEY), 49, "with eight, every one")
  local key = clerk.script()
  for _, row in ipairs(bundle.scripts[key]) do
    if row.op == "message" then same(type(bundle.text[row[1]]), "string", row[1] .. " is written") end
    if row.op == "pokemart" then same(row.items, TmShops.KEY, "their list") end
  end
  on = false
  same(clerk.isOn(), false, "NEW MOVES off: nobody")
  same(#env.Marts.itemsFor(TmShops.KEY), 0, "and nothing")
end

testElsewhere(); testTowns(); testStores(); testRegions(); testAllSold(); testInstall()
print(("%d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
