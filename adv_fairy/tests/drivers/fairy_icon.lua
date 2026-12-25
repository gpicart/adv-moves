-- The FAIRY icon on the real screens: the summary of Emerald, Ruby
-- and Sapphire with its contest
-- page left alone; FireRed/LeafGreen's Pokedex, which stopped with an
-- error on a Fairy species.  The pixels are read back from the badge calls
-- and the sheet; the screenshots are for the eye.
local U = require("tests.drivers.util")
local version = os.getenv("ADV_DRIVER_VERSION")
local dir = os.getenv("POKEPORT_SHOT_DIR")
local checks, fails = 0, 0

local function check(ok, what)
  checks = checks + 1
  if not ok then fails = fails + 1 end
  print((ok and "ok   " or "FAIL ") .. what)
end

local function shot(game, name)
  if dir then U.still(game, ("%s/%s_%s.png"):format(dir, version, name)) end
end

-- What `draw` paints on a blank 32x16 canvas: how many pixels are pink.
local function pinkPixels(draw)
  local G = love.graphics
  local canvas = G.newCanvas(32, 16)
  G.push("all")
  G.reset()
  G.setCanvas(canvas)
  local ok, err = pcall(draw, G)
  G.pop()
  if not ok then return 0, err end
  local count, data = 0, canvas:newImageData()
  for y = 0, 15 do
    for x = 0, 31 do
      local r, g, b = data:getPixel(x, y)
      if math.floor(r * 255 + 0.5) == 231 and math.floor(g * 255 + 0.5) == 123
        and math.floor(b * 255 + 0.5) == 173 then count = count + 1 end
    end
  end
  return count
end

local function testBadges()
  for _, name in ipairs({ "summary_chrome", "pokedex_chrome" }) do
    local chrome = require("src.ui.game3." .. name)
    local n, err = pinkPixels(function() chrome.drawTypeBadge(18, 0, 0) end)
    check(n > 150, name .. " draws FAIRY " .. tostring(err or n))
    check(pinkPixels(function() chrome.drawTypeBadge(17, 0, 0) end) == 0, name .. " keeps DARK")
  end
end

local function testPokedex(game, session, species)
  local Dex = require("src.core.game3.dex")
  Dex.setSeen(session.dex, species)
  Dex.setCaught(session.dex, species)
  local D = require("src.ui.game3.screens").get("pokedex", session)
  D.show(session.dex, { session = session, mode = "kanto" })
  U.wait(60)
  for _ = 2, species do U.tap(game, "down"); U.wait(3) end
  shot(game, "fairy_icon_list")
  for _ = 1, 2 do U.tap(game, "a"); U.wait(40) end
  check(D.screen == "data" and D.dataPage == 2, "the Pokedex shows a Fairy species")
  shot(game, "fairy_icon_dex")
end

-- The sheet the Hoenn summary draws from, on each page.
local function testSummary(game, session)
  local Kit = require("src.ui.game3.rse.scene_kit")
  local Summary = require("src.ui.game3.summary_menu")
  local image, given = Kit.image, nil
  Kit.image = function(path, ...)
    local sheet = image(path, ...)
    if tostring(path):find("move_types%.png$") then given = sheet end
    return sheet
  end
  Summary.openMenu(session.party, 1, { session = session })
  U.wait(60)
  local function icon()
    return pinkPixels(function(G) G.draw(given, 0, -18 * 16) end)
  end
  shot(game, "fairy_icon_info")
  check(icon() > 150, "the info page has FAIRY")
  for _ = 1, 3 do U.tap(game, "right"); U.wait(40) end
  shot(game, "fairy_icon_contest")
  check(icon() == 0, "the contest page keeps the contest's icon")
  Kit.image = image
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  local ok, err = pcall(function()
    local session = require("src.core.game3.runtime").getSession()
    local species = require("src.core.game3.constants").of(version).species.byName.SPECIES_CLEFAIRY
    session.party = {}
    require("src.core.game3.party").giveMon(session, species, 30, "CLEFAIRY")
    if version ~= "firered" and version ~= "leafgreen" then
      testSummary(game, session)
    else
      testBadges()
      testPokedex(game, session, species)
    end
  end)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
