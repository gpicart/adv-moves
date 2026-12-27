-- HELD POCKET (docs/dev/held-pocket-plan.md): the items a Pokemon holds have
-- a pocket of their own, second in the bag.
--
-- Only what the bag shows is split.  The items stay in the ITEMS pocket of
-- the save, so it has the same shape with this pocket, without it and
-- without the mod.  The engine reads a fixed list of pockets
-- (core/game3/bag.lua POCKET_KEYS) and would leave a real one out.
local HeldPocket = {}

HeldPocket.ID, HeldPocket.LABEL, HeldPocket.PLACE = "HELD_ITEMS", "HELD ITEMS", 2

-- BrightPowder to the Stick, the same numbers in every Gen 3 game; Dragon
-- Scale and Up-Grade are among them but only serve to evolve.
local FIRST, LAST = 179, 225
local EVOLVE_ONLY = { [201] = true, [218] = true }

-- Whose bag is another one: src/HeldPocketRuby.lua.
local RUBY = { ruby = true, sapphire = true }

function HeldPocket.isHeld(number, ours)
  if not number then return false end
  if ours[number] then return true end
  return number >= FIRST and number <= LAST and not EVOLVE_ONLY[number]
end

-- The rows of ITEMS that go in the pocket (`wanted` true), or the others.
local function pick(rows, wanted, isHeld)
  local out = {}
  for _, row in ipairs(rows) do
    if isHeld(row.id) == wanted then out[#out + 1] = row end
  end
  return out
end

local function has(order)
  for _, pocket in ipairs(order) do
    if pocket == HeldPocket.ID then return true end
  end
  return false
end

-- The pocket's place among the others: `applyProfile` fills them in again
-- each time the bag opens.
local function installOrder(env)
  local ItemsData = env.ItemsData
  env.Patch.wrap(ItemsData, "applyProfile", "adv_items.heldpocket", function(original, version, ...)
    local bag = original(version, ...)
    local order = ItemsData.BAG_POCKET_ORDER
    env.isRuby = RUBY[env.gameOf(version)] == true
    if not (env.isLesson() or has(order)) then
      table.insert(order, HeldPocket.PLACE, HeldPocket.ID)
    end
    return bag
  end)
end

-- The names are asked one by one, in the game's language.
local function installLabel(ItemsData)
  local names = ItemsData.POCKET_LABEL
  ItemsData.POCKET_LABEL = setmetatable({}, { __index = function(_, pocket)
    if pocket == HeldPocket.ID then return HeldPocket.LABEL end
    return names[pocket]
  end })
end

-- What each pocket shows.  Storing in the PC opens ITEMS and cannot leave
-- it, so there it shows everything; Ruby and Sapphire's bag can leave it.
local function installList(env)
  local Menu = env.BagMenu
  env.Patch.wrap(Menu, "list", "adv_items.heldpocket", function(original, pocket)
    pocket = pocket or Menu.currentPocket()
    if pocket == HeldPocket.ID then return pick(original("ITEMS"), true, env.isHeld) end
    local isWhole = (Menu._location == "itempc" and not env.isRuby) or not env.isSplit()
    if pocket ~= "ITEMS" or isWhole then return original(pocket) end
    return pick(original("ITEMS"), false, env.isHeld)
  end)
end

-- GIVE from the party opens the bag on the pocket.
local function installGive(env)
  env.Patch.wrap(env.BagMenu, "show", "adv_items.heldpocket", function(original, bag, opts, ...)
    if opts and opts.location == "party" and not (opts.pocket or opts.pocketIdx) then
      local ours = { pocket = HeldPocket.ID }
      for key, value in pairs(opts) do ours[key] = value end
      opts = ours
    end
    return original(bag, opts, ...)
  end)
end

-- Puts the slots of one pocket back among the stored ones: each place that
-- `belongs` to the pocket takes the next of them.  Should their number not
-- match, nothing moves: no item may be lost here.
function HeldPocket.merge(stored, shown, belongs)
  local out, taken = {}, 0
  for i, slot in ipairs(stored) do
    if belongs(slot) then
      taken = taken + 1
      slot = shown[taken]
    end
    out[i] = slot
  end
  return taken == #shown and #out == #stored and out or stored
end

-- Whether a slot is one that the pocket shows.
local function shownIn(pocket, isHeld)
  return function(slot)
    return (tonumber(slot.qty) or 0) > 0 and isHeld(slot.id) == (pocket == HeldPocket.ID)
  end
end

-- The stored place of the pocket's `index`th item, for the two that share
-- ITEMS.
function HeldPocket.storedIndex(pockets, pocket, index, isHeld)
  if pocket ~= HeldPocket.ID and pocket ~= "ITEMS" then return nil end
  local belongs, count = shownIn(pocket, isHeld), 0
  for i, slot in ipairs(pockets.ITEMS) do
    if belongs(slot) then count = count + 1 end
    if count == index then return i end
  end
  return nil
end

-- Runs `action` with only the pocket's own slots where the engine looks for
-- them, as it moves an item by its position on the screen.
function HeldPocket.lend(pockets, pocket, isHeld, action)
  local stored, shown, belongs = pockets.ITEMS, {}, shownIn(pocket, isHeld)
  for _, slot in ipairs(stored) do
    if belongs(slot) then shown[#shown + 1] = slot end
  end
  pockets[pocket] = shown
  local ok, result = pcall(action)
  shown = pockets[pocket]   -- the engine may have made a new list
  pockets[HeldPocket.ID] = nil
  pockets.ITEMS = HeldPocket.merge(stored, shown, belongs)
  if not ok then error(result, 0) end
  return result
end

-- An input of the bag with the open pocket's slots lent, if it is one of
-- the two that share ITEMS.
local function lent(env, original, input, ...)
  local Menu = env.BagMenu
  local pocket, pockets, more = Menu.currentPocket(), Menu._bag and Menu._bag.pockets, { ... }
  if not (pockets and env.isSplit() and (pocket == HeldPocket.ID or pocket == "ITEMS")) then
    return original(input, ...)
  end
  return HeldPocket.lend(pockets, pocket, env.isHeld, function() return original(input, unpack(more)) end)
end

-- Moving with SELECT.
local function installMove(env)
  env.Patch.wrap(env.BagMenu, "handleInput", "adv_items.heldpocket", function(original, input)
    if env.BagMenu.mode ~= "move" then return original(input) end
    return lent(env, original, input)
  end)
end

-- The open bag's picture is the ITEMS one.  Kanto's asks by the pocket's
-- number, so those after ours count one less.
local function installPictures(env)
  env.Patch.wrap(env.BagChrome, "frameForPocket", "adv_items.heldpocket", function(original, index)
    local n = tonumber(index) or 1
    if n >= HeldPocket.PLACE and env.isSplit() then n = n - 1 end
    return original(n)
  end)
  local Hoenn = env.HoennBag
  Hoenn.BAG_FRAME[HeldPocket.ID] = Hoenn.BAG_FRAME.ITEMS
  Hoenn.GRIDS[HeldPocket.ID] = Hoenn.GRIDS.ITEMS
end

-- What src/HeldPocketRuby.lua asks of this one.
local function installRuby(env)
  env.lent = function(input, Bag, original) return lent(env, original, input, Bag) end
  env.storedIndex = function(bag, pocket, index)
    return HeldPocket.storedIndex(bag.pockets, pocket, index, env.isHeld)
  end
  env.Ruby.install(env)
end

-- The catching lessons and the Teachy TV press the buttons by themselves,
-- counting the games' own pockets.  Returns whether one is running.
local function watchLessons(env)
  local isOpening = false
  env.Patch.wrap(env.BagMenu, "showPokedude", "adv_items.heldpocket", function(original, ...)
    isOpening = true
    local ok, err = pcall(original, ...)
    isOpening = false
    if not ok then error(err, 0) end
  end)
  -- It puts the cursor of every pocket back, ours too.
  env.Patch.wrap(env.TeachyTv, "finishPokedudeBag", "adv_items.heldpocket", function(original, ...)
    env.ItemsData.applyProfile(env.sessionGame(env.TeachyTv._session))
    return original(...)
  end)
  return function()
    local Tv = env.TeachyTv
    return isOpening or env.BagMenu.isPokedude()
      or (Tv.suspended and Tv.bagDemo.finished == false) or false
  end
end

-- `env`: the engine's modules, src/HeldPocketRuby.lua as `Ruby`, love(),
-- `isHeld` from an item's id, `gameOf` from a version as applyProfile takes
-- it, `sessionGame` from a session.
function HeldPocket.install(env)
  env.isLesson = watchLessons(env)
  env.isSplit = function() return has(env.ItemsData.BAG_POCKET_ORDER) end
  installOrder(env)
  installLabel(env.ItemsData)
  installList(env)
  installGive(env)
  installMove(env)
  installPictures(env)
  installRuby(env)
end

return HeldPocket
