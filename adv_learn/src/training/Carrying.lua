-- The three items (Items.lua) in the engine's terms: their records, pictures,
-- the party menu they open and what they say.
local folder = (...):gsub("[^.]+$", "")
local shared = folder:gsub("training%.$", "shared.")
local function load(name) return require(folder .. name) end

local Carrying = {}

local TAG = "adv_learn.items"

-- Whether the family has the items to give: after a League, once, and with
-- room for all of them.
function Carrying.giftAsker(mod, parts)
  local World, Items, Bag = require(shared .. "World"), load("Items"), require("src.core.game3.bag")
  local Profile = require("src.core.game3.profile")
  local function gameClear()
    local flag = parts.Flags.forVersion(Profile.active().id).IDS.FLAG_SYS_GAME_CLEAR
    return parts.Flags.getFlag(parts.Space.getStore(), nil, flag) == true
  end
  return function()
    if mod.save:get("familygift") or not load("Places").isChampion(World, mod.find, gameClear) then return false end
    local bag, missing = parts.Runtime.getSession().bag, 0
    for _, row in ipairs(Items.ROWS) do
      if not Bag.has(bag, row.number) then missing = missing + 1 end
    end
    local pocket = parts.ItemsData.CAPACITY.KEY_ITEMS or 0
    return missing > 0 and #(bag.pockets.KEY_ITEMS or {}) + missing <= pocket
  end
end

-- The party menu over whatever is open: done(mon), or nil for nobody.
local function chooser(parts)
  local PartyMenu = require("src.ui.game3.party_menu")
  return function(done)
    local session, picked = parts.Runtime.getSession(), nil
    local function resume() done(picked) end
    PartyMenu.show(session.party, nil, { mode = "choose", session = session,
      onSelect = function(slot) picked = session.party[tonumber(slot) or 0] end,
      onClose = function() if not parts.Runtime.defer(resume) then resume() end end })
  end
end

-- What an item says after a visit: in the bag it was used from, or on the map.
local function say(text)
  local BagMenu = require("src.ui.game3.bag_menu")
  if not BagMenu.isOpen() then return require("src.ui.game3.message").show(text) end
  BagMenu.mode, BagMenu.messageText = "message", text
end

-- Their pictures; and SELECT, which the engine lets no mod ask for: its
-- content refuses the field.
local function installLook(parts, Items)
  local Patch = require(shared .. "Patch")
  local Icons = require(shared .. "Icons")
  local icons = {
    Patch = Patch, tag = TAG, art = load("ItemArt"), byNumber = Items.BY_NUMBER,
    love = function() return love end,
    toNumber = function(id) return parts.ItemsData.toNumericId(id) or tonumber(id) end,
  }
  Icons.installKanto(icons, require("src.ui.game3.bag_chrome"))
  Icons.installHoenn(icons, require("src.ui.game3.rse.bag_chrome"))
  Patch.wrap(parts.ItemsData, "info", TAG, function(original, id)
    local info = original(id)
    if info and Items.BY_NUMBER[tonumber(info.id)] then info.registrability = 1 end
    return info
  end)
end

function Carrying.install(mod, parts, visits, on)
  local Items, people = load("Items"), {}
  for _, row in ipairs(load("Family").ROWS) do people[row.id] = row end
  local env = {
    visits = visits, person = function(id) return people[id] end, on = on,
    map = require(shared .. "World").currentMap, choose = chooser(parts), say = say,
    party = function() return parts.Runtime.getSession().party or {} end,
  }
  for _, refused in ipairs(Items.register(mod.content, function(row) return Items.use(env, row) end)) do
    print("[adv_learn] item refused: " .. refused)
  end
  installLook(parts, Items)
end

return Carrying
