-- HELD POCKET in Ruby and Sapphire (docs/dev/held-pocket-plan.md), whose bag
-- (src/ui/game3/rs/bag_menu.lua) has five pockets written in: left and right
-- count to five, there are five dots, and each pocket's sign is a picture
-- chosen by number.  It also takes and swaps items by their place on the
-- screen.  src/HeldPocket.lua has the rest.
local HeldPocketRuby = {}

-- The sign's size and place, and the dots' row; the game's five start at 40.
local SIGN = { x = 32, y = 80, w = 64, h = 16 }
local DOTS = { x = 28, y = 72, size = 8 }

-- "Held Items" in the letters of the game's own signs: from which sign, the
-- rectangle, and where it goes.  The d is an o with the stem of an l.
local LETTERS = {
  { sign = 3, x = 38, y = 1, w = 6, to = 5 },    -- the H of TMs & HMs
  { sign = 4, x = 19, y = 1, w = 6, to = 11 },   -- the e of Berries
  { sign = 2, x = 46, y = 1, w = 2, to = 17 },   -- the l of Poke Balls
  { sign = 2, x = 12, y = 5, w = 6, to = 20 },   -- its o
  { sign = 2, x = 46, y = 1, w = 2, to = 24 },
  { sign = 1, x = 17, y = 1, w = 32, to = 30 },  -- Items
}
local BOTTOM = SIGN.h - 2   -- the last row over the sign's edge

local function toImage(love, data)
  local image = love.graphics.newImage(data)
  image:setFilter("nearest", "nearest")
  return image
end

local function sameColor(r, g, b, r2, g2, b2)
  return math.abs(r - r2) + math.abs(g - g2) + math.abs(b - b2) < 0.01
end

-- Copies a letter without the sign's own colour.
local function putLetter(data, from, letter, r, g, b)
  for y = letter.y, BOTTOM do
    for x = 0, letter.w - 1 do
      local r2, g2, b2 = from:getPixel(letter.x + x, y)
      if not sameColor(r, g, b, r2, g2, b2) then data:setPixel(letter.to + x, y, r2, g2, b2, 1) end
    end
  end
end

-- The sign, from the paths of the game's five.
function HeldPocketRuby.sign(love, paths)
  local signs = {}
  for i, path in ipairs(paths) do signs[i] = love.image.newImageData(path) end
  local data = love.image.newImageData(paths[1])
  local r, g, b = data:getPixel(1, BOTTOM)
  for y = 1, BOTTOM do
    for x = 0, SIGN.w - 1 do data:setPixel(x, y, r, g, b, 1) end
  end
  for _, letter in ipairs(LETTERS) do putLetter(data, signs[letter.sign], letter, r, g, b) end
  return toImage(love, data)
end

-- The bag's background with a dot for each pocket, the open one's marked.
function HeldPocketRuby.background(love, paths, open, count)
  local data = love.image.newImageData(paths.background)
  local selected, idle = love.image.newImageData(paths.selected), love.image.newImageData(paths.idle)
  for number = 1, count do
    local dot = number == open and selected or idle
    for y = 0, DOTS.size - 1 do
      for x = 0, DOTS.size - 1 do
        local r, g, b, a = dot:getPixel(x, y)
        if a > 0 then data:setPixel(DOTS.x + number * DOTS.size + x, DOTS.y + y, r, g, b, 1) end
      end
    end
  end
  return toImage(love, data)
end

-- A list with ours put second: a copy, or the game's would keep it.
local function withOurs(list, at, ours)
  local out = {}
  for i, value in ipairs(list) do out[i] = value end
  table.insert(out, at, ours)
  return out
end

-- The pictures of one manifest (the game's list of them), built once.
local function gallery(env, manifest)
  local made = {}
  local function once(key, build)
    made[key] = made[key] or build()
    return made[key]
  end
  local function side(open, count, name)
    local female, dots, bg = name == "female", manifest.indicators, manifest.layers.bg
    return once(name .. open, function()
      return HeldPocketRuby.background(env.love(), {
        background = female and bg.variants.female or bg.png,
        selected = female and dots.selectedFemale or dots.selected,
        idle = female and dots.idleFemale or dots.idle,
      }, open, count)
    end)
  end
  local function sign(name)
    return once(name, function()
      local paths = {}
      for i, label in ipairs(manifest.labels) do paths[i] = label[name] end
      return HeldPocketRuby.sign(env.love(), paths)
    end)
  end
  return { side = side, sign = sign }
end

-- What the manifest says while the bag is drawn: the sprites open the bag on
-- ours as on ITEMS, whose pose follows the closed one.
local function changes(manifest, pictures, open, count)
  local out = {
    { manifest, "labels", withOurs(manifest.labels, 2,
      { male = pictures.sign("male"), female = pictures.sign("female") }) },
    { manifest.layers, "bg", { png = pictures.side(open, count, "male"),
      variants = { female = pictures.side(open, count, "female") } } },
    { manifest, "indicators", nil },
  }
  for _, name in ipairs({ "male", "female" }) do
    local sprite = manifest.sprites[name]
    out[#out + 1] = { sprite, "anims", withOurs(sprite.anims, 3, sprite.anims[2]) }
  end
  return out
end

local function swapIn(list)
  for _, change in ipairs(list) do
    local owner, key = change[1], change[2]
    change[3], owner[key] = owner[key], change[3]
  end
end

local function installDraw(env)
  local galleries = setmetatable({}, { __mode = "k" })
  -- The bag asks for a picture by its path; ours come already built.
  env.Patch.wrap(env.SceneKit, "image", "adv_items.heldpocket", function(original, path)
    if path ~= nil and type(path) ~= "string" then return path end
    return original(path)
  end)
  env.Patch.wrap(env.RubyBag, "draw", "adv_items.heldpocket", function(original, Bag, ...)
    Bag = Bag or env.BagMenu
    local manifest = env.SceneKit.manifest("rse/bag")
    if not (Bag.open and env.isSplit() and manifest and manifest.indicators) then return original(Bag, ...) end
    galleries[manifest] = galleries[manifest] or gallery(env, manifest)
    local count = #env.ItemsData.BAG_POCKET_ORDER
    local list = changes(manifest, galleries[manifest], Bag.pocketIdx, count)
    swapIn(list)
    local ok, err = pcall(original, Bag, ...)
    swapIn(list)
    if not ok then error(err, 0) end
  end)
end

-- Opens a pocket where its cursor was.
local function goTo(Bag, index)
  Bag.pocketIdx = index
  local at, count = Bag._rsBag.pos[index], #Bag.list() + 1
  Bag.cursor = math.min(at and at.cursor or 1, count)
  Bag.scroll = math.min(at and at.scroll or 0, Bag.cursor - 1)
end

-- Picking a Berry opens the fourth pocket, now the fifth.
local function installOpening(env)
  env.Patch.wrap(env.RubyBag, "onShow", "adv_items.heldpocket", function(original, Bag, ...)
    original(Bag, ...)
    if not (env.isSplit() and (Bag._location == "berry_tree" or Bag._location == "blender")) then return end
    for index, pocket in ipairs(env.ItemsData.BAG_POCKET_ORDER) do
      if pocket == "BERRY_POUCH" then goTo(Bag, index) end
    end
  end)
end

-- Left and right go round every pocket; swapping looks at the open one.
local function installKeys(env)
  env.Patch.wrap(env.RubyBag, "handleInput", "adv_items.heldpocket", function(original, input, Bag)
    Bag = Bag or env.BagMenu
    if not (Bag.open and env.isSplit()) then return original(input, Bag) end
    local before, turn, state = Bag.pocketIdx, Bag._switch, Bag._rsBag
    env.isTaking = true
    local ok, err = pcall(state and state.swap and env.lent or original, input, Bag, original)
    env.isTaking = false
    if not ok then error(err, 0) end
    if Bag.open and Bag._switch and Bag._switch ~= turn then
      goTo(Bag, (before - 1 + Bag._switch.dir) % #env.ItemsData.BAG_POCKET_ORDER + 1)
    end
  end)
end

-- Tossing and storing take from a place of the pocket shown.
local function installTaking(env)
  env.Patch.wrap(env.Bag, "removeSlot", "adv_items.heldpocket", function(original, bag, pocket, index, ...)
    local stored = env.isTaking and env.storedIndex(bag, pocket, index)
    if stored then pocket, index = "ITEMS", stored end
    return original(bag, pocket, index, ...)
  end)
end

-- `env`: that of src/HeldPocket.lua, with RubyBag, SceneKit, Bag and love();
-- `isSplit` says whether the pocket is there, `lent` handles an input with
-- the open pocket's own slots, `storedIndex` turns a place shown into the
-- stored one.
function HeldPocketRuby.install(env)
  installDraw(env)
  installOpening(env)
  installKeys(env)
  installTaking(env)
end

return HeldPocketRuby
