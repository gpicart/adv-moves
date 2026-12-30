-- ITEM SHOPS (docs/dev/items-plan.md): a second clerk in every town mart
-- from three badges on, who sells things to hold and the rarer Poke Balls.
-- The clerk who was there keeps their own list.  What is sold is
-- src/ShopStock.lua's, what is said src/ShopScript.lua's and the clothes
-- src/ClerkLook.lua's.
--
-- The new clerk is one of the engine's runtime objects, which a save does
-- not hold: `Shops.refresh` puts them there each time a mart is entered.
local Shops = {}

Shops.BADGES = 3
Shops.OWNER = "adv_items"

local STAYS_PUT = { [7] = true, [8] = true, [9] = true, [10] = true }  -- movement types that only look one way
local FACE_RIGHT = 10

-- The clerk of a town mart: the one behind the counter, facing the shop.
local function clerkOf(mapId, events)
  if type(mapId) ~= "string" or not mapId:find("_MART$") or mapId:find("FRONTIER") then return nil end
  local map = events[mapId]
  for _, object in ipairs(map and map.objects or {}) do
    if object.y == 3 and (object.x == 1 or object.x == 2) and object.movementType == FACE_RIGHT then
      return object
    end
  end
end
Shops.clerkOf = clerkOf

-- The first town mart whose clerk's script will do lends its manners.
local function installScript(env, bundle)
  local Script = env.Script
  if rawget(bundle.scripts, Script.KEY) then return true end
  local maps = {}
  for mapId in pairs(bundle.events) do maps[#maps + 1] = mapId end
  table.sort(maps)
  for _, mapId in ipairs(maps) do
    local clerk = clerkOf(mapId, bundle.events)
    if clerk and Script.write(bundle, bundle.scripts[clerk.scriptKey], #env.Stock.LISTS, env.toText) then
      return true
    end
  end
  return false
end

-- The question's menu, among the game's own.
local function installMenu(env)
  local labels = {}
  for i, list in ipairs(env.Stock.LISTS) do labels[i] = list.label end
  labels[#labels + 1] = "CANCEL"
  env.Multichoice.LISTS[env.Script.MENU] = { labels = labels }
end

local function ourClerk(env, mapId)
  for _, def in ipairs(env.Objects.runtimeByMap[mapId] or {}) do
    if def.owner == Shops.OWNER then return def end
  end
end

-- In two marts a customer stands where the player would to talk to the new
-- clerk: one step to the right.
local function clearSpot(env, x, y)
  local object = env.Objects.at(x, y)
  if not object or object.runtime or not STAYS_PUT[object.def and object.def.movementType] then return end
  if env.Objects.at(x + 1, y) or env.playerAt(x + 1, y) then return end
  object.cellX = object.cellX + 1
  object.px = (object.px or 0) + env.CELL
  if object.targetX then object.targetX = object.targetX + 1 end
  if object.homeX then object.homeX = object.homeX + 1 end
end

-- On entering or reloading a map: the clerk is there from three badges, all
-- of one region.
function Shops.refresh(env, mapId)
  local bundle = env.bundle()
  local clerk = bundle and bundle.events and clerkOf(mapId, bundle.events)
  if not clerk then return end
  local there = ourClerk(env, mapId)
  if env.badges() < Shops.BADGES then
    if there then env.Objects.removeRuntimeObject(there.id, Shops.OWNER) end
    return
  end
  if not installScript(env, bundle) then return end
  installMenu(env)
  local graphics = env.Look.of(env, clerk.graphicsId)
  clearSpot(env, clerk.x + 2, clerk.y - 1)
  if there then return end
  return env.Objects.addRuntimeObject(mapId, {
    x = clerk.x, y = clerk.y - 1, elevation = clerk.elevation,
    graphicsId = graphics, graphics = graphics,
    region = clerk.region,  -- whose pictures the number is of, with A Tale Across the Sea
    movementType = FACE_RIGHT, rangeX = 0, rangeY = 0, scriptKey = env.Script.KEY,
  }, Shops.OWNER)
end

-- The clerk for another mod's own person, such as the one who works in a
-- house of A Tale Across the Sea (its docs/dev/house-plan.md):
--   isOn()     whether there is one
--   missing()  how many badges the player lacks for them to sell something
--   script()   writes their script in the game's data and answers with its
--              key; nil when it cannot.  Asked on entering the map.
function Shops.elsewhere(env)
  return {
    isOn = function() return true end,
    missing = function() return math.max(0, Shops.BADGES - env.badges()) end,
    script = function()
      local bundle = env.bundle()
      if not bundle or not installScript(env, bundle) then return nil end
      installMenu(env)
      return env.Script.KEY
    end,
  }
end

-- env = { Marts, Objects, Multichoice, OwSprites, Space, Patch, CELL,
--         Stock, Script, Look, fairy, toText(text), bundle(),
--         badges() (the most the player has in one region), isChampion(),
--         playerAt(x, y) }
-- Returns the clerk for a mod that has them work elsewhere: Shops.elsewhere.
function Shops.install(env, events)
  local listOf = {}
  for i in ipairs(env.Stock.LISTS) do listOf[env.Script.listKey(i)] = i end
  env.Patch.wrap(env.Marts, "itemsFor", "adv_items.shops", function(original, key)
    if listOf[key] then return env.Stock.items(listOf[key], env.badges(), env.fairy, env.isChampion()) end
    return original(key)
  end)
  env.Look.install(env)
  local function refresh(event) Shops.refresh(env, event and event.mapId) end
  events:on("map.entered", refresh)
  events:on("map.reloaded", refresh)
  return Shops.elsewhere(env)
end

return Shops
