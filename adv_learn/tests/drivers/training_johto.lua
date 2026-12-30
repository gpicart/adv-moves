-- Driver: Mr. EV's family in Johto, inside A Tale Across the Sea
-- (tools/driver.sh).
--   EMERALD_ROM=<path> tools/driver.sh adv_learn/tests/drivers/training_johto.lua \
--     ../adv-across-the-sea/adv_across_the_sea
-- That mod with Johto open, and FireRed imported in the same identity
-- already.  Nobody with the other regions' badges; the meeting in Goldenrod
-- with three of Johto's; a visit to each of the three; then in Mauville they
-- have taken the boat, and the other way round.  Pictures in
-- POKEPORT_SHOT_DIR.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local GOLDENROD, MAUVILLE = "JO_GOLDENROD_CENTER", "EM_MAUVILLE_CITY_POKEMON_CENTER_1F"
local ELSEWHERE = "JO_VIOLET_CENTER"
local WALL = { [GOLDENROD] = 14, [MAUVILLE] = 13 }
local dir = os.getenv("POKEPORT_SHOT_DIR")
local fails, checks, E, G = 0, 0, {}, nil
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. msg)
end
local function shot(name) if dir then U.still(G, ("%s/family_johto_%s.png"):format(dir, name)) end end

local function load()
  E.PartyMenu = require("src.ui.game3.party_menu")
  E.Runtime, E.Objects = require("src.core.game3.runtime"), require("src.core.game3.objects")
  E.Warp, E.Space = require("src.core.game3.warp"), require("src.core.game3.scripting.space")
  E.Flags, E.Choice = require("src.core.game3.scripting.flags"), require("src.ui.game3.choice")
  E.Message, E.Player = require("src.ui.game3.message"), require("src.core.game3.player")
  E.Stack = require("src.ui.game3.stack")
  E.sea, E.training = G.mods.exports.adv_across_the_sea, G.mods.exports.adv_learn.training
  E.johto = require("mods.adv_across_the_sea.src.Johto")
end

-- The first `own` badges of Johto and the first `others` of the other regions.
local function badges(own, others)
  local first = E.johto.flags + E.johto.story.flags.ZEPHYR_BADGE
  for i = 1, 8 do
    E.Flags.setFlag(E.Space.getStore(), nil, first + i - 1, i <= own)
    for _, region in ipairs(E.sea.regions()) do region.setBadge(i, i <= others) end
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

local function busy() return E.Space.getVm():isRunning() end

local function family(map)
  local list = {}
  for _, def in ipairs(E.Objects.runtimeByMap[map] or {}) do
    if def.owner == E.training.People.OWNER then list[#list + 1] = E.Objects._byId[def.localId] end
  end
  return list
end

local function atWall(map, msg)
  local list, right = family(map), true
  for i, person in ipairs(list) do
    right = right and person.cellX == WALL[map] and person.cellY == E.training.Family.TOP + i - 1
      and person.facing == "left"
  end
  check(#list == 3 and right, msg)
end

-- Lets them talk; B says no to a visit.  Returns the boxes said.
local function listen()
  local seen, boxes = nil, 0
  for _ = 1, 400 do
    U.wait(10)
    if not busy() then break end
    if E.Message.isWaiting() or E.Choice.isOpen() then
      if seen ~= E.Message._pages then seen, boxes = E.Message._pages, boxes + 1 end
      U.tap(G, "b")
    end
  end
  U.wait(30)
  return boxes
end

local function meeting(map)
  go(map, 7, 8, "up")
  check(busy(), map .. ": the family is met at the door")
  shot("meeting")
  check(listen() == 5, "in five boxes")
  atWall(map, "and walks to the wall")
end

local function greeting(map)
  go(map, WALL[map] - 1, E.training.Family.TOP, "right")
  atWall(map, map .. ": at the wall already")
  check(not busy(), "with no meeting")
  U.tap(G, "a")
  local long = listen()
  U.tap(G, "a")
  local short = listen()
  check(long == short + 1, ("they took the boat, said once: %d boxes and then %d"):format(long, short))
end

local function onScreen() return E.Stack.has("adv_learn.training") end

-- YES, the first Pokemon, their screen, and back.
local function visit(i)
  go(ELSEWHERE, 7, 7, "up")
  go(GOLDENROD, WALL[GOLDENROD] - 1, E.training.Family.TOP + i - 1, "right")
  if i == 1 then shot("wall") end
  for _ = 1, 60 do
    if onScreen() then break end
    U.tap(G, "a")
    U.wait(25)
  end
  check(onScreen(), E.training.Family.ROWS[i].id .. ": their screen opens")
  shot(E.training.Family.ROWS[i].id)
  U.tap(G, "b")
  U.wait(60)
  check(not onScreen() and E.PartyMenu.open, "B goes back to choosing a Pokemon")
  U.tap(G, "b")
  U.wait(30)
  listen()
  check(not busy() and not onScreen(), "and the talk ends")
end

local function play()
  local session = E.Runtime.getSession()
  session.party, session.money = {}, 9000
  require("src.core.game3.party").giveMonToPlayer(session, 157, 36)
  badges(2, 8)
  go(GOLDENROD, 7, 8, "up")
  check(#family(GOLDENROD) == 0, "nobody with two of Johto's and all the others'")
  go(ELSEWHERE, 7, 7, "up")
  badges(3, 0)
  meeting(GOLDENROD)
  for i = 1, 3 do visit(i) end
  check(session.money == 9000, "going back is free")
  go(MAUVILLE, 7, 7, "up")
  check(#family(MAUVILLE) == 0, "Johto's badges do not bring them to Mauville")
  go(ELSEWHERE, 7, 7, "up")
  badges(3, 3)
  greeting(MAUVILLE)
  go(ELSEWHERE, 7, 7, "up")
  E.training.forget()
  meeting(MAUVILLE)
  greeting(GOLDENROD)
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
  local ok, err = xpcall(play, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("training in johto: %d/%d checks passed"):format(checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
