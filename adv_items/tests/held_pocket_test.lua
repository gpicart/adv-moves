-- The bag's HELD ITEMS pocket (src/HeldPocket.lua) on stand-in engine
-- modules.  The real bag is the driver's job (drivers/held_pocket.lua).
package.path = "./?.lua;" .. package.path
local HeldPocket = require("adv_items.src.HeldPocket")
local HeldPocketRuby = require("adv_items.src.HeldPocketRuby")
local Items = require("adv_items.src.Items")
local Patch = require("adv_items.src.shared.Patch")

local checks, failures = 0, 0
local function same(got, want, what)
  checks = checks + 1
  if got == want then return end
  failures = failures + 1
  print(("FAIL %s: got %s, want %s"):format(what, tostring(got), tostring(want)))
end

local function isHeld(id) return HeldPocket.isHeld(id, Items.BY_NUMBER) end

-- The numbers of a list of slots or rows.
local function ids(list)
  local out = {}
  for i, slot in ipairs(list) do out[i] = slot.id end
  return table.concat(out, " ")
end

local function slots(...)
  local out = {}
  for i, id in ipairs({ ... }) do out[i] = { id = id, qty = 1 } end
  return out
end

local ORDERS = { firered = { "ITEMS", "KEY_ITEMS", "POKE_BALLS" },
  ruby = { "ITEMS", "POKE_BALLS", "TM_CASE", "BERRY_POUCH", "KEY_ITEMS" } }

local function rubyBag()
  local Bag = { onShow = function() end, handleInput = function() end }
  function Bag.draw() Bag.paint() end
  return Bag
end

-- An engine with a bag that opens, lists and moves as bag_menu.lua does.
local function engine(version)
  local ItemsData = { BAG_POCKET_ORDER = {}, POCKET_LABEL = { ITEMS = "OBJETS" } }
  function ItemsData.applyProfile()
    local order = ItemsData.BAG_POCKET_ORDER
    for i = #order, 1, -1 do order[i] = nil end
    for i, pocket in ipairs(ORDERS[version] or ORDERS.firered) do order[i] = pocket end
    return "bag"
  end
  local Menu = { _bag = { pockets = { ITEMS = slots(13, 200, 22, 700, 215) } }, mode = "list" }
  function Menu.currentPocket() return ItemsData.BAG_POCKET_ORDER[Menu.pocketIdx] end
  function Menu.list(pocket) return Menu._bag.pockets[pocket or Menu.currentPocket()] or {} end
  function Menu.show(_, opts)
    ItemsData.applyProfile(version)
    Menu._location, Menu.pocketIdx = opts.location, 1
    for i, pocket in ipairs(ItemsData.BAG_POCKET_ORDER) do
      if pocket == opts.pocket then Menu.pocketIdx = i end
    end
  end
  function Menu.showPokedude(bag) Menu.show(bag, { pocket = "ITEMS" }) Menu.isLesson = true end
  function Menu.isPokedude() return Menu.isLesson == true end
  function Menu.handleInput(input)
    if input == "fail" then error("engine error") end
    local list = Menu._bag.pockets[Menu.currentPocket()]
    if Menu.mode == "move" then table.insert(list, input.to, table.remove(list, input.from)) end
  end
  local env = {
    ItemsData = ItemsData, BagMenu = Menu, Patch = Patch, isHeld = isHeld,
    BagChrome = { frameForPocket = function(i) return ({ 2, 3, 1 })[i] end },
    HoennBag = { BAG_FRAME = { ITEMS = 1 }, GRIDS = { ITEMS = { "USE" } } },
    TeachyTv = { suspended = false, bagDemo = {}, finishPokedudeBag = function() end },
    Ruby = version == "ruby" and { install = function() end } or HeldPocketRuby,
    RubyBag = rubyBag(), SceneKit = { image = function() end }, Bag = { removeSlot = function() end },
    love = function() end,
    gameOf = function(v) return v end,
    sessionGame = function() return version end,
  }
  HeldPocket.install(env)
  return env, Menu
end

local function testWhat()
  local count = 0
  for number = 1, 400 do if isHeld(number) then count = count + 1 end end
  same(count, 45, "the games' own")
  for _, row in ipairs(Items.ROWS) do same(isHeld(row[2]), true, row[1]) end
  for _, number in ipairs({ 13, 44, 139, 178, 201, 218, 226 }) do same(isHeld(number), false, "item " .. number) end
  same(isHeld(nil), false, "no number")
end

local function testShown()
  local env, Menu = engine("emerald")
  Menu.show(nil, {})
  local order = env.ItemsData.BAG_POCKET_ORDER
  same(table.concat(order, " "), "ITEMS HELD_ITEMS KEY_ITEMS POKE_BALLS", "second")
  same(env.ItemsData.applyProfile("emerald"), "bag", "passes the engine's answer on")
  same(#order, 4, "once")
  same(env.ItemsData.POCKET_LABEL.HELD_ITEMS, "HELD ITEMS", "its name")
  same(env.ItemsData.POCKET_LABEL.ITEMS, "OBJETS", "the game's names")
  same(ids(Menu.list()), "13 22", "ITEMS")
  same(ids(Menu.list("HELD_ITEMS")), "200 700 215", "HELD ITEMS")
  same(#Menu.list("KEY_ITEMS"), 0, "the others as they are")
  same(ids(Menu._bag.pockets.ITEMS), "13 200 22 700 215", "the stored pocket holds all")
end

local function testPlaces()
  local env, Menu = engine("firered")
  Menu.show(nil, { location = "party" })
  same(Menu.currentPocket(), "HELD_ITEMS", "GIVE opens on it")
  Menu.show(nil, { location = "itempc", pocket = "ITEMS" })
  same(#Menu.list(), 5, "the PC stores from the whole pocket")
  local frame = env.BagChrome.frameForPocket
  same(table.concat({ frame(1), frame(2), frame(3), frame(4) }, " "), "2 2 3 1", "Kanto's bag pictures")
  same(env.HoennBag.BAG_FRAME.HELD_ITEMS, 1, "Hoenn's bag picture")
end

local function testMove()
  local _, Menu = engine("emerald")
  Menu.show(nil, { pocket = "HELD_ITEMS" })
  Menu.mode = "move"
  Menu.handleInput({ from = 3, to = 1 })
  same(ids(Menu._bag.pockets.ITEMS), "13 215 22 200 700", "moved among the held ones")
  same(Menu._bag.pockets.HELD_ITEMS, nil, "nothing of ours stays in the bag")
  Menu.show(nil, { pocket = "ITEMS" })
  Menu.handleInput({ from = 2, to = 1 })
  same(ids(Menu._bag.pockets.ITEMS), "22 215 13 200 700", "moved among the others")
  same(pcall(Menu.handleInput, "fail"), false, "the engine's error goes on")
  same(#Menu._bag.pockets.ITEMS, 5, "and the bag is whole")
end

local function testMerge()
  local function belongs(slot) return isHeld(slot.id) end
  local stored = slots(13, 200, 700)
  same(HeldPocket.merge(stored, slots(700), belongs), stored, "one short: nothing moves")
  same(HeldPocket.merge(stored, slots(700, 200, 215), belongs), stored, "one more: nothing moves")
end

local function testLessons()
  local env, Menu = engine("firered")
  local order = env.ItemsData.BAG_POCKET_ORDER
  Menu.showPokedude()
  same(#order, 3, "a lesson has the game's pockets")
  same(ids(Menu.list()), "13 200 22 700 215", "and its ITEMS")
  Menu.isLesson = false
  env.TeachyTv.suspended, env.TeachyTv.bagDemo.finished = true, false
  Menu.show(nil, {})
  same(#order, 3, "the Teachy TV too")
  env.TeachyTv.bagDemo.finished = true
  env.TeachyTv.finishPokedudeBag()
  same(#order, 4, "back when it ends")
end

-- Ruby's bag, with its five pockets written in.
local function rubyEngine()
  local env, Menu, taken = engine("ruby")
  local Ruby = env.RubyBag
  Menu.open, Menu._rsBag, Menu.cursor, Menu.scroll = true, { pos = {} }, 1, 0
  function Ruby.onShow(Bag) if Bag._location == "blender" then Bag.pocketIdx = 4 end end
  function Ruby.handleInput(input, Bag)
    if input.dir then
      Bag.pocketIdx = (Bag.pocketIdx - 1 + input.dir) % 5 + 1
      Bag._switch = { dir = input.dir }
    elseif input.take then
      env.Bag.removeSlot(Bag._bag, Bag.currentPocket(), input.take, 1)
    elseif input.swap then
      local list = Bag._bag.pockets[Bag.currentPocket()]
      list[1], list[input.swap] = list[input.swap], list[1]
    end
  end
  function env.Bag.removeSlot(_, pocket, index, qty) taken = pocket .. " " .. index .. " " .. qty end
  HeldPocketRuby.install(env)
  Menu.show(nil, {})
  return env, Menu, Ruby, function() return taken end
end

local function testRubyKeys()
  local env, Menu, Ruby = rubyEngine()
  same(env.ItemsData.BAG_POCKET_ORDER[2], "HELD_ITEMS", "in Ruby too")
  local seen = {}
  Menu._rsBag.pos[2] = { cursor = 3, scroll = 1 }
  for i = 1, 6 do
    Ruby.handleInput({ dir = 1 }, Menu)
    seen[i] = Menu.pocketIdx
    if i == 1 then same(Menu.cursor .. " " .. Menu.scroll, "3 1", "its cursor is back") end
  end
  same(table.concat(seen, " "), "2 3 4 5 6 1", "right goes round the six")
  Ruby.handleInput({ dir = -1 }, Menu)
  same(Menu.pocketIdx, 6, "left from the first goes to the last")
  Menu._location = "blender"
  Ruby.onShow(Menu)
  same(Menu.currentPocket(), "BERRY_POUCH", "the blender opens the Berries")
  Menu.show(nil, { location = "itempc", pocket = "ITEMS" })
  same(#Menu.list(), 2, "the PC can go to the other pocket, so it is split")
end

local function testRubyTaking()
  local env, Menu, Ruby, taken = rubyEngine()
  Menu.show(nil, { pocket = "HELD_ITEMS" })
  Ruby.handleInput({ take = 3 }, Menu)
  same(taken(), "ITEMS 5 1", "the third held item, where it is stored")
  Menu.show(nil, { pocket = "ITEMS" })
  Ruby.handleInput({ take = 2 }, Menu)
  same(taken(), "ITEMS 3 1", "and the second of the others")
  Menu.pocketIdx = 3
  Ruby.handleInput({ take = 2 }, Menu)
  same(taken(), "POKE_BALLS 2 1", "the other pockets as they are")
  env.Bag.removeSlot(nil, "ITEMS", 2, 1)
  same(taken(), "ITEMS 2 1", "and nobody else is touched")
  Menu.show(nil, { pocket = "HELD_ITEMS" })
  Menu._rsBag.swap = 1
  Ruby.handleInput({ swap = 3 }, Menu)
  same(ids(Menu._bag.pockets.ITEMS), "13 215 22 700 200", "SELECT swaps two held items")
end

-- The manifest is the game's while the bag is not being drawn.
local function testRubyDraw()
  local env, Menu, Ruby = rubyEngine()
  local manifest = { labels = { "a", "b", "c", "d", "e" }, indicators = {}, layers = { bg = { variants = {} } },
    sprites = { male = { anims = { 0, 1, 2, 3, 4, 5 } }, female = { anims = { 0, 1, 2, 3, 4, 5 } } } }
  for i, name in ipairs(manifest.labels) do manifest.labels[i] = { male = name, female = name } end
  local shown
  env.SceneKit.manifest = function() return manifest end
  HeldPocketRuby.sign = function() return "sign" end
  HeldPocketRuby.background = function(_, _, open, count) return open .. "/" .. count end
  Ruby.paint = function()
    local labels, pose = manifest.labels, manifest.sprites.male.anims[3]
    shown = labels[2].male .. labels[3].male .. pose .. manifest.layers.bg.png
    if Menu.fails then error("engine error") end
  end
  Menu.pocketIdx = 2
  Ruby.draw(Menu)
  same(shown, "signb12/6", "our sign second, ITEMS' pose, two of six dots")
  same(#manifest.labels + #manifest.sprites.male.anims, 11, "and back to the game's")
  Menu.fails = true
  same(pcall(Ruby.draw, Menu), false, "the engine's error goes on")
  same(manifest.labels[2].male, "b", "back to the game's all the same")
end

testWhat()
testShown()
testPlaces()
testMove()
testMerge()
testLessons()
testRubyKeys()
testRubyTaking()
testRubyDraw()
print(("held_pocket_test: %d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
