-- Driver: the new items' pictures in a real Gen 3 game (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/item_icons.lua
-- Every new item has its own picture, the games' items keep theirs, and the
-- shop's list shows each one: pictures in POKEPORT_SHOT_DIR (Ruby and
-- Sapphire show no pictures of items).  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR")
local fails, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end

-- The rows with a picture: the ones on sale.
local function drawn(Items)
  local rows = {}
  for _, row in ipairs(Items.ROWS) do
    if row[2] <= Items.LAST_SOLD then rows[#rows + 1] = row end
  end
  return rows
end

local function checkImages(Items)
  local Kanto, seen = require("src.ui.game3.bag_chrome"), {}
  for _, row in ipairs(drawn(Items)) do
    local image = Kanto.iconImage(row[2])
    check(image and image:getWidth() == 24 and image:getHeight() == 24 and not seen[image],
      row[1] .. " has a picture of its own")
    if image then seen[image] = true end
  end
end

local function shop(game, Items)
  local Shop, list = require("src.ui.game3.shop_menu"), {}
  for _, row in ipairs(drawn(Items)) do list[#list + 1] = row[2] end
  list[#list + 1] = 186
  Shop.show({ items = list, session = require("src.core.game3.runtime").getSession() })
  U.wait(60)
  U.tap(game, "a")
  U.wait(90)
  for i = 1, #list do
    U.shot(game, ("%s/%s_icon%02d.png"):format(dir, version, i))
    U.tap(game, "down")
    U.wait(12)
  end
  check(Shop.open, "the shop shows them")
  Shop.close()
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  local ok, err = pcall(function()
    local Items = assert(game.mods.exports.adv_items, "adv_items did not load").Items
    checkImages(Items)
    shop(game, Items)
  end)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
