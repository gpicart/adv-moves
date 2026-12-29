-- Driver: the people the mods lend to a mod with a place of its own for them
-- (tools/driver.sh): the clerk of the items, the one of the new TMs, the
-- tutor who knows it all, and the one who does what MR. EV's family does.
--   EMERALD_ROM=<path> tools/driver.sh shared/tests/drivers/elsewhere.lua
-- Each one is put beside the player in a room and talked to by the buttons,
-- with few badges and with many.  Pictures in POKEPORT_SHOT_DIR.
local U = require("tests.drivers.util")

local dir = os.getenv("POKEPORT_SHOT_DIR")
local ROOM, OWNER = "EM_OLDALE_TOWN_POKEMON_CENTER_1F", "elsewhere"
local MACHOKE, MONEY = 67, 9000
local fails, checks, E, G = 0, 0, {}, nil
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. msg)
  return cond
end

local function load()
  E.Runtime, E.Objects = require("src.core.game3.runtime"), require("src.core.game3.objects")
  E.Warp, E.Space = require("src.core.game3.warp"), require("src.core.game3.scripting.space")
  E.Flags, E.Shop = require("src.core.game3.scripting.flags"), require("src.ui.game3.shop_menu")
  E.Choice, E.PartyMenu = require("src.ui.game3.choice"), require("src.ui.game3.party_menu")
  E.Stack = require("src.ui.game3.stack")
  local mods = G.mods.exports
  E.items, E.tms = mods.adv_items.clerk, mods.adv_movesets.tmClerk
  E.tutor, E.coach = mods.adv_movesets.tutor, mods.adv_learn.coach
end

local function shot(name) if dir then U.still(G, ("%s/elsewhere_%s.png"):format(dir, name)) end end

local function badges(count)
  for i = 1, 8 do E.Flags.setBadge(E.Space.getStore(), i, i <= count) end
end

local function waitFor(isDone, limit)
  for _ = 1, limit or 300 do
    if isDone() then return true end
    U.wait(1)
  end
  return isDone()
end

-- A until something opens.
local function press(isDone, limit)
  for _ = 1, limit or 30 do
    if isDone() then return true end
    U.tap(G, "a")
    U.wait(20)
  end
  return isDone()
end

local function isBusy() return E.Space.getVm():isRunning() end

local function leave()
  for _ = 1, 60 do
    if not isBusy() then return true end
    U.tap(G, "b")
    U.wait(12)
  end
  return not isBusy()
end

-- The lent person, in front of the player.
local function meet(lent)
  for _, def in ipairs(E.Objects.runtimeByMap[ROOM] or {}) do
    if def.owner == OWNER then E.Objects.removeRuntimeObject(def.id, OWNER) end
  end
  E.Warp.request(E.Runtime._mod, G, ROOM, 4, 6, "left", {})
  U.wait(10)
  waitFor(function() return E.Objects._mapId == ROOM and not E.Warp.isBusy() end)
  U.wait(30)
  local graphics = lent.graphics or 44
  E.Objects.addRuntimeObject(ROOM, { x = 3, y = 6, elevation = 3, graphicsId = graphics, graphics = graphics,
    movementType = 10, rangeX = 0, rangeY = 0, scriptKey = lent.script() }, OWNER)
  U.wait(10)
end

local function move(down)
  for _ = 1, down do
    U.tap(G, "down")
    U.wait(8)
  end
end

local function sells(lent, menu)
  meet(lent)
  if menu then
    press(E.Choice.isOpen)
    shot("items")
  end
  if not press(function() return E.Shop.open end) then return nil end
  return #E.Shop._items
end

local function clerks()
  badges(0)
  check(E.items.missing() == 3 and E.tms.missing() == 1, "with no badge both wait")
  badges(3)
  check(E.items.missing() == 0 and (sells(E.items, true) or 0) > 5, "items with three badges")
  check(leave(), "and out")
  check(sells(E.tms) == 8, "the TMs of three badges")
  shot("tms")
  check(leave(), "and out")
  badges(8)
  check(sells(E.tms) == 49, "every TM with eight")
  check(leave(), "and out")
end

local function lessons()
  badges(0)
  meet(E.tutor)
  check(press(E.Choice.isOpen) and #E.Choice.options == 3, "two lessons with no badge")
  check(leave(), "and out")
  badges(8)
  meet(E.tutor)
  check(press(E.Choice.isOpen) and #E.Choice.options == 6, "a page of lessons with eight")
  shot("tutor")
  move(4)
  U.tap(G, "a")
  U.wait(20)
  check(E.Choice.isOpen() and E.Choice.options[1] ~= "BUG BITE", "MORE shows others")
  shot("tutor_more")
  U.tap(G, "a")
  check(waitFor(function() return E.PartyMenu.open end), "a lesson asks for a POKeMON")
  check(leave(), "and out")
end

local function training()
  local session = E.Runtime.getSession()
  check(E.coach.isOn(), "TRAINERS is on")
  badges(2)
  check(E.coach.missing(ROOM) == 1, "one badge to go")
  badges(3)
  for index, title in ipairs({ "effort", "talent", "nature" }) do
    session.money = MONEY
    meet(E.coach)
    check(press(E.Choice.isOpen) and #E.Choice.options == 4, "the three, and CANCEL")
    if index == 1 then shot("coach") end
    move(index - 1)
    U.tap(G, "a")
    U.wait(30)
    check(waitFor(function() return E.Choice.kind == "yesno" end), title .. ": the price is asked")
    shot("coach_" .. title)
    check(press(function() return E.PartyMenu.open end), title .. ": whose")
    check(press(function() return E.Stack.has("adv_learn.training") end), title .. ": its screen")
    U.wait(20)
    shot("coach_" .. title .. "_screen")
    check(leave() and session.money == MONEY, title .. ": out, for free")
  end
  session.money = 10
  meet(E.coach)
  press(function() return E.Choice.kind == "yesno" end)
  U.tap(G, "a")
  U.wait(60)
  check(not E.PartyMenu.open and leave() and session.money == 10, "without money nobody trains")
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
  local session = E.Runtime.getSession()
  session.party = {}
  require("src.core.game3.party").giveMonToPlayer(session, MACHOKE, 30)
  local ok, err = xpcall(function()
    clerks()
    lessons()
    training()
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("elsewhere: %d/%d checks passed"):format(checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
