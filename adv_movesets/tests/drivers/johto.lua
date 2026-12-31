-- Driver: the new TMs and tutors in Johto, inside A Tale Across the Sea
-- (tools/driver.sh).
--   EMERALD_ROM=<path> tools/driver.sh adv_movesets/tests/drivers/johto.lua \
--     ../adv-across-the-sea/adv_across_the_sea
-- That mod's `johto` branch, and FireRed imported in the same identity
-- already.  Talks to the clerk of every gym town with the other regions'
-- badges, and then with the town's; to Goldenrod's; to the second
-- clerk of Advance Items, there from three badges of one region; finds each tutor only with
-- enough badges, hears the first one's introduction, and is taught by them.  Pictures in
-- POKEPORT_SHOT_DIR.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local dir = os.getenv("POKEPORT_SHOT_DIR")
local FIRST_BADGE, BUTTERFREE, BUG_BITE = "ZEPHYR_BADGE", 12, 101
local OWNER = "adv_movesets.tutors"
local fails, checks, E, G = 0, 0, {}, nil
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. msg)
  return cond
end

-- By badge: the shop, where its clerk is talked to from, and how many TMs.
local TOWNS = {
  { "JO_VIOLET_MART", 4, 3, "left", 3 }, { "JO_AZALEA_MART", 4, 3, "left", 3 }, false,
  { "JO_ECRUTEAK_MART", 4, 3, "left", 2 }, { "JO_CIANWOOD_PHARMACY", 4, 4, "up", 8 },
  { "JO_OLIVINE_MART", 4, 3, "left", 8 }, { "JO_MAHOGANY_SHOP", 3, 2, "left", 7 },
  { "JO_BLACKTHORN_MART", 4, 3, "left", 16 },
}
-- By tutor: the center, where they are talked to from, and the badges.
local TUTORS = {
  { "JO_AZALEA_CENTER", 10, 5, "right", 0 }, { "JO_GOLDENROD_CENTER", 10, 5, "right", 5 },
  { "JO_CIANWOOD_CENTER", 12, 4, "down", 5 }, { "JO_BLACKTHORN_CENTER", 12, 4, "down", 8 },
  { "JO_LEAGUE_CENTER", 10, 13, "up", 8 },
}

local function load()
  E.Runtime, E.Objects = require("src.core.game3.runtime"), require("src.core.game3.objects")
  E.Warp, E.Space = require("src.core.game3.warp"), require("src.core.game3.scripting.space")
  E.Flags, E.Shop = require("src.core.game3.scripting.flags"), require("src.ui.game3.shop_menu")
  E.Choice, E.PartyMenu = require("src.ui.game3.choice"), require("src.ui.game3.party_menu")
  E.sea = G.mods.exports.adv_across_the_sea
  E.johto = require("mods.adv_across_the_sea.src.Johto")
end

local function setFlag(name, on)
  E.Flags.setFlag(E.Space.getStore(), nil, E.johto.flags + E.johto.story.flags[name], on)
end

-- The first `own` of Johto's badges and the first `others` of Hoenn's.
local function badges(own, others)
  local first = E.johto.flags + E.johto.story.flags[FIRST_BADGE]
  for i = 1, 8 do
    E.Flags.setFlag(E.Space.getStore(), nil, first + i - 1, i <= own)
    for _, region in ipairs(E.sea.regions()) do region.setBadge(i, region.id == "hoenn" and i <= others) end
  end
end

local function go(map, x, y, facing)
  U.wait(30)
  E.Warp.request(E.Runtime._mod, G, map, x, y, facing, {})
  for _ = 1, 400 do
    U.wait(1)
    if E.Objects._mapId == map and not E.Warp.isBusy() then break end
  end
  U.wait(30)
end

local function press(isDone, limit)
  for _ = 1, limit or 30 do
    if isDone() then return true end
    U.tap(G, "a")
    U.wait(20)
  end
  return isDone()
end

local function leave()
  for _ = 1, 25 do
    if E.Shop.open then E.Shop.close() end
    U.tap(G, "b")
    U.wait(6)
  end
end

local function shot(name) if dir then U.still(G, ("%s/johto_%s.png"):format(dir, name)) end end

-- Talks to the clerk in front: how many new TMs they sell, nil if none sells.
local function newTms()
  if not press(function() return E.Shop.open end) then return nil end
  local n = 0
  for _, item in ipairs(E.Shop._items) do
    local id = tonumber(type(item) == "table" and (item.id or item[1]) or item) or 0
    if id >= 751 and id <= 799 then n = n + 1 end
  end
  return n
end

local function sells(place)
  go(place[1], place[2], place[3], place[4])
  local n = newTms()
  leave()
  return n
end

local function towns()
  -- Mahogany's shop once TEAM ROCKET is out of it.
  for _, name in ipairs({ "HIDEOUT_GONE", "CABINET_GONE", "LANCE_OFF_SHOP" }) do setFlag(name, true) end
  setFlag("GRANNY_AWAY", false)
  for badge, place in ipairs(TOWNS) do
    if place then
      badges(badge - 1, 8)
      local before = sells(place)
      badges(badge, 0)
      local after = sells(place)
      check(before == 0 and after == place[5], ("%s: %s new TMs with every badge of Hoenn, %s with its own"):format(
        place[1], tostring(before), tostring(after)))
    end
  end
end

local function store()
  local place = { "JO_GOLDENROD_STORE_5F", 3, 7, "left" }
  badges(0, 0)
  check(sells(place) == 0, "Goldenrod's store without badges: none")
  badges(3, 0)
  check(sells(place) == 8, "with three of Johto's: those of the first three")
  badges(3, 2)
  check(sells(place) == 8, "with two of Hoenn's more: the same")
  badges(3, 5)
  check(sells(place) == 18, "with five of Hoenn's: those of the first five")
  badges(2, 8)
  check(sells(place) == 49, "with two and Hoenn's eight: every one")
  badges(8, 0)
  go(place[1], place[2], place[3], place[4])
  check(newTms() == 49, "with eight: every one")
  shot("store")
  leave()
end

local function tutorAt(map, owner)
  for _, def in ipairs(E.Objects.runtimeByMap[map] or {}) do
    if def.owner == (owner or OWNER) then return def end
  end
end

-- Advance Items' second clerk, from three badges on, Johto's among them.
local function secondClerk()
  local map = "JO_VIOLET_MART"
  badges(2, 2)
  go(map, 4, 2, "left")
  check(not tutorAt(map, "adv_items"), map .. ": no second clerk with two of Johto's badges and two of Hoenn's")
  go("JO_VIOLET_CENTER", 7, 7, "up")
  badges(3, 0)
  go(map, 4, 2, "left")
  check(tutorAt(map, "adv_items"), map .. ": there with three")
  shot("clerk")
  check(newTms() == 0 and #E.Shop._items > 5, "and sells things to hold, no TMs")
  shot("clerk_shop")
  leave()
end

-- Comes in by the door for the first time in the save: the tutor walks up,
-- introduces themselves and goes back; the next time in, nobody moves.
local function introduction()
  local map = TUTORS[1][1]
  local function busy() return E.Space.getVm():isRunning() end
  badges(0, 0)
  go(map, 7, 8, "up")
  check(busy(), "by the door: the first tutor comes")
  for page = 1, 20 do
    U.wait(260)
    shot("visit" .. page)
    U.tap(G, "a")
    U.wait(60)
    if not require("src.ui.game3.message").open then break end
  end
  for _ = 1, 400 do if not busy() then break end U.wait(1) end
  check(not busy(), "and goes back")
  go("JO_VIOLET_CENTER", 7, 7, "up")
  go(map, 7, 8, "up")
  check(not busy(), "the next time in nobody comes")
end

local function tutors()
  for i, place in ipairs(TUTORS) do
    local map, needs = place[1], place[5]
    if needs > 0 then
      badges(needs - 1, 0)
      go(map, place[2], place[3], place[4])
      check(not tutorAt(map), ("%s: nobody with %d badges"):format(map, needs - 1))
      go("JO_VIOLET_CENTER", 7, 7, "up")
    end
    badges(needs, 0)
    go(map, place[2], place[3], place[4])
    check(tutorAt(map), ("%s: the tutor with %d"):format(map, needs))
    shot("tutor" .. i)
    check(press(E.Choice.isOpen), map .. ": and their menu")
    shot("tutor" .. i .. "_menu")
    leave()
  end
end

-- By the buttons, as a player would: the first move to the only POKeMON.
local function lesson()
  local session, move = E.Runtime.getSession(), G.mods.exports.adv_movesets.tutorMoves[BUG_BITE].move
  session.party = {}
  require("src.core.game3.party").giveMonToPlayer(session, BUTTERFREE, 30)
  local first = TUTORS[1]
  go(first[1], first[2], first[3], first[4])
  local function knows()
    for _, id in ipairs(session.party[1].moves) do
      if (type(id) == "table" and id.id or id) == move then return true end
    end
  end
  check(not knows() and press(knows, 60), "Azalea's tutor teaches BUG BITE to a BUTTERFREE")
  leave()
end

return function(game)
  G = game
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  load()
  local ok, err = xpcall(function()
    towns()
    store()
    secondClerk()
    introduction()
    tutors()
    lesson()
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("johto: %d/%d checks passed"):format(checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
