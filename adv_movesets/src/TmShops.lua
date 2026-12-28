-- Where the new TMs are sold (docs/dev/tms-plan.md).  A town's own clerk
-- sells its gym's TMs once its leader is beaten; the department stores'
-- TM clerks sell every one the badges allow.
local TmShops = {}

-- Map name without the game's prefix: the badge of the town's gym.
TmShops.TOWNS = {
  RUSTBORO_CITY_MART = 1, SLATEPORT_CITY_MART = 2, MAUVILLE_CITY_MART = 3, LAVARIDGE_TOWN_MART = 4,
  PETALBURG_CITY_MART = 5, FORTREE_CITY_MART = 6, MOSSDEEP_CITY_MART = 7, SOOTOPOLIS_CITY_MART = 8,
  PEWTER_CITY_MART = 1, CERULEAN_CITY_MART = 2, VERMILION_CITY_MART = 3,
  FUCHSIA_CITY_MART = 5, SAFFRON_CITY_MART = 6, CINNABAR_ISLAND_MART = 7, VIRIDIAN_CITY_MART = 8,
  -- Johto, of A Tale Across the Sea.  Two of its towns have a shop but no mart.
  VIOLET_MART = 1, AZALEA_MART = 2, ECRUTEAK_MART = 4, CIANWOOD_PHARMACY = 5, OLIVINE_MART = 6,
  MAHOGANY_SHOP = 7, BLACKTHORN_MART = 8,
}
TmShops.STORES = {
  LILYCOVE_CITY_DEPARTMENT_STORE_4F = true, CELADON_CITY_DEPARTMENT_STORE_2F = true, GOLDENROD_STORE_5F = true,
}

-- Badges of one region a player needs for a TM of each badge, whichever
-- they won first: the power rule (60 below five badges, 80 below eight).
local function needs(badge)
  return badge >= 8 and 8 or badge >= 5 and 5 or 0
end

local function without(prefixed)
  return type(prefixed) == "string" and prefixed:match("^%u%u_(.+)$") or nil
end
TmShops.place = without

-- The new TMs in order that pass keep(tm).
local function pick(set, keep)
  local list = {}
  for number, tm in pairs(set) do
    if keep(tm) then list[#list + 1] = number end
  end
  table.sort(list)
  return list
end

-- A department store's clerk sells the kinds of TM they already have:
-- Lilycove has one for attacks and one for the rest, Celadon and Goldenrod
-- one for both.
local function kinds(env, items)
  local attacks, others = false, false
  for _, id in ipairs(items) do
    if env.isTm(id) then
      if env.powerOf(id) > 0 then attacks = true else others = true end
    end
  end
  return attacks, others
end

-- What a mart adds to `items`, its own list.  env: set (the TMs), badges()
-- (the most the player has in one region), hasBadge(n), isTm(item), powerOf(item).
function TmShops.extra(env, mapId, items)
  local place = without(mapId)
  local town = TmShops.TOWNS[place]
  if town then
    if not env.hasBadge(town) or env.badges() < needs(town) then return {} end
    return pick(env.set, function(tm) return tm.badge == town end)
  end
  if not TmShops.STORES[place] then return {} end
  local count, attacks, others = env.badges(), kinds(env, items)
  return pick(env.set, function(tm)
    if tm.badge > count then return false end
    if tm.rec.power > 0 then return attacks end
    return others
  end)
end

-- env also: Marts, Patch, on(), currentMap().
function TmShops.install(env)
  env.Patch.wrap(env.Marts, "itemsFor", "adv_movesets.tms", function(original, key)
    local items, entry = original(key)
    if not items or not env.on() then return items, entry end
    local more = TmShops.extra(env, env.currentMap(), items)
    if #more == 0 then return items, entry end
    local list = {}
    for _, id in ipairs(items) do list[#list + 1] = id end
    for _, id in ipairs(more) do list[#list + 1] = id end
    return list, entry
  end)
end

return TmShops
