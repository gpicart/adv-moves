-- ITEM SHOPS (docs/dev/items-plan.md): a second clerk in every town mart
-- from three badges on, who sells things to hold and the rarer Poke Balls.
-- The clerk who was there keeps their own list.
--
-- The new clerk is one of the engine's runtime objects, which a save does
-- not hold: `Shops.refresh` puts them there each time a mart is entered.
local Shops = {}

Shops.BADGES = 3
Shops.KEY = "adv_items:clerk"   -- the clerk's script and list
Shops.OWNER = "adv_items"

-- Gen 3 item numbers, the same in the five games.
Shops.STRONG = { 200, 186, 219 }  -- Leftovers, Choice Band, Shell Bell
Shops.TYPE_ITEMS = { 217, 215, 209, 208, 205, 212, 207, 211, 203, 210, 214, 188, 204, 213, 216, 206, 199 }
Shops.BALLS = { 6, 7, 8, 9, 10, 11, 12 }
Shops.PRICE = { strong = 4000, typeItem = 1000 }

local FAIRY_FEATHER = 710
local STAYS_PUT = { [7] = true, [8] = true, [9] = true, [10] = true }  -- movement types that only look one way
local FACE_RIGHT = 10

local function append(list, more)
  for _, id in ipairs(more) do list[#list + 1] = id end
end

-- What the clerk sells.  `ours` lists the new items' numbers.
function Shops.stock(ours, fairy)
  local list = {}
  for _, id in ipairs(ours) do
    if id ~= FAIRY_FEATHER then list[#list + 1] = id end
  end
  append(list, Shops.STRONG)
  append(list, Shops.TYPE_ITEMS)
  if fairy then list[#list + 1] = FAIRY_FEATHER end
  append(list, Shops.BALLS)
  return list
end

-- The game's own price for a Choice Band is 100: the old items on the list
-- cost what the new ones do.  Returns the numbers the game lacks.
function Shops.setPrices(content)
  local price, missing = {}, {}
  for _, id in ipairs(Shops.STRONG) do price[id] = Shops.PRICE.strong end
  for _, id in ipairs(Shops.TYPE_ITEMS) do price[id] = Shops.PRICE.typeItem end
  local names = {}
  for id, rec in content.items:each() do
    if price[rec.index] then names[rec.index] = id end
  end
  for index, value in pairs(price) do
    if names[index] then
      content.items:patch(names[index], { price = value })
    else
      missing[#missing + 1] = tostring(index)
    end
  end
  return missing
end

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

local TALK = { lock = true, faceplayer = true, message = true, waitmessage = true, pokemart = true,
  loadword = true, callstd = true, release = true, ["end"] = true }

-- The game's own clerk script with our list in it, so the clerk greets and
-- says goodbye as the others do.  Only a script without conditions will do
-- (Viridian's clerk has a parcel to hand over).  Nil when none is found.
local function newScript(rows)
  local copy, sells = {}, false
  for _, row in ipairs(rows or {}) do
    if row.op == "goto_if" or row.op == "goto" then return nil end
    if TALK[row.op] then
      local own = {}
      for k, v in pairs(row) do own[k] = v end
      if row.op == "pokemart" then own[1], own.items, own.ptr, sells = Shops.KEY, Shops.KEY, Shops.KEY, true end
      copy[#copy + 1] = own
    end
  end
  return sells and copy or nil
end
Shops.newScript = newScript

-- FireRed and LeafGreen's scripts open with a check of the Mystery Gift
-- questionnaire that jumps away: not a condition of the shop's.
local function withoutOpening(rows)
  for i, row in ipairs(rows or {}) do
    if row.op == "lock" then
      local rest = {}
      for j = i, #rows do rest[#rest + 1] = rows[j] end
      return rest
    end
  end
end

local function installScript(bundle)
  if rawget(bundle.scripts, Shops.KEY) then return true end
  local maps = {}
  for mapId in pairs(bundle.events) do maps[#maps + 1] = mapId end
  table.sort(maps)
  for _, mapId in ipairs(maps) do
    local clerk = clerkOf(mapId, bundle.events)
    local script = clerk and newScript(withoutOpening(bundle.scripts[clerk.scriptKey]))
    if script then
      bundle.scripts[Shops.KEY] = script
      return true
    end
  end
  return false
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

-- On entering or reloading a map: the clerk is there from three badges.
function Shops.refresh(env, mapId)
  local bundle = env.bundle()
  local clerk = bundle and bundle.events and clerkOf(mapId, bundle.events)
  if not clerk then return end
  local there = ourClerk(env, mapId)
  if env.badges() < Shops.BADGES then
    if there then env.Objects.removeRuntimeObject(there.id, Shops.OWNER) end
    return
  end
  if not installScript(bundle) then return end
  clearSpot(env, clerk.x + 2, clerk.y - 1)
  if there then return end
  return env.Objects.addRuntimeObject(mapId, {
    x = clerk.x, y = clerk.y - 1, elevation = clerk.elevation,
    graphicsId = clerk.graphicsId, graphics = clerk.graphicsId,
    region = clerk.region,  -- whose pictures the number is of, with A Tale Across the Sea
    movementType = FACE_RIGHT, rangeX = 0, rangeY = 0, scriptKey = Shops.KEY,
  }, Shops.OWNER)
end

-- env = { Marts, Objects, Patch, CELL, bundle(), badges(), playerAt(x, y),
--         stock }
function Shops.install(env, events)
  env.Patch.wrap(env.Marts, "itemsFor", "adv_items.shops", function(original, key)
    if key == Shops.KEY then return env.stock end
    return original(key)
  end)
  local function refresh(event) Shops.refresh(env, event and event.mapId) end
  events:on("map.entered", refresh)
  events:on("map.reloaded", refresh)
end

return Shops
