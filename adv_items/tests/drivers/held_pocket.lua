-- Driver: the bag's HELD ITEMS pocket in a real Gen 3 game (tools/driver.sh).
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_items/tests/drivers/held_pocket.lua
-- Phase 1 opens the bag, then moves, tosses, sells, stores and gives held
-- items with the pad, runs the lessons that press the buttons by themselves
-- and saves.  Two more runs continue that save, each saving again:
--   ADV_PHASE=2 DRIVER_MODS=none ...   without the mod
--   ADV_PHASE=3 ...                    with it again
-- and compare the stored bag with the one phase 1 wrote beside the pictures
-- in POKEPORT_SHOT_DIR.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local phase = tonumber(os.getenv("ADV_PHASE")) or 1
local isKanto = version == "firered" or version == "leafgreen"
local isRuby = version == "ruby" or version == "sapphire"
local HELD = "HELD_ITEMS"
local fails, checks, E = 0, 0, {}

-- Potion, Leftovers, Super Potion, Muscle Band, Repel, King's Rock, Berry
-- Juice, Charcoal, Dragon Scale, Choice Band; some Balls and a Berry.
local BAG = { { 13, 5 }, { 200, 1 }, { 22, 12 }, { 700, 3 }, { 86, 6 }, { 187, 1 }, { 44, 2 },
  { 215, 4 }, { 201, 1 }, { 186, 2 }, { 4, 20 }, { 3, 11 }, { 139, 9 } }

local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. " phase " .. phase .. ": " .. msg)
end

local function same(got, want, what)
  check(got == want, ("%s: %s"):format(what, tostring(got) .. (got == want and "" or ", want " .. tostring(want))))
end

local function press(game, ...)
  for _, key in ipairs({ ... }) do U.tap(game, key) U.wait(24) end
end

local function shot(game, name) U.shot(game, ("%s/%s_held_%s.png"):format(dir, version, name)) end

local function load()
  E.Bag, E.Items = require("src.core.game3.bag"), require("src.core.game3.items_data")
  E.Menu, E.Party = require("src.ui.game3.bag_menu"), require("src.core.game3.party")
  E.PartyMenu, E.Storage = require("src.ui.game3.party_menu"), require("src.core.game3.storage")
  E.Tv, E.Fade = require("src.ui.game3.teachy_tv"), require("src.ui.game3.fade")
  E.session = require("src.core.game3.runtime").getSession()
end

-- "13:5 22:12": every place of a list, in order.
local function text(list)
  local out = {}
  for i, slot in ipairs(list) do out[i] = E.Items.toNumericId(slot.id) .. ":" .. slot.qty end
  return table.concat(out, " ")
end

local function stored() return text(E.session.bag.pockets.ITEMS) end

local function open(opts)
  opts = opts or {}
  opts.session = E.session
  E.Menu.show(E.session.bag, opts)
  U.wait(50)
end

local function shut()
  if E.Menu.open then E.Menu.close() end
  U.wait(20)
end

local function checkShown(game)
  open()
  same(table.concat(E.Items.BAG_POCKET_ORDER, " "):match("^ITEMS " .. HELD .. " ") ~= nil, true, "second in the bag")
  same(text(E.Menu.list("ITEMS")), "13:5 22:12 86:6 44:2 201:1", "ITEMS shows")
  shot(game, "1_items")
  press(game, "right", "down")
  U.wait(30)
  same(E.Menu.currentPocket(), HELD, "one press to the right")
  same(text(E.Menu.list()), "200:1 700:3 187:1 215:4 186:2", "HELD ITEMS shows")
  shot(game, "2_held")
  press(game, "a")
  shot(game, "3_menu")
  press(game, "b", "right")
  U.wait(30)
  shot(game, "4_next")
  same(E.Menu.currentPocket(), isKanto and "KEY_ITEMS" or "POKE_BALLS", "the next pocket is the game's")
  shut()
end

-- Ruby and Sapphire swap two items instead.
local function checkSwap(game)
  open({ pocket = HELD })
  press(game, "up", "up", "up", "up", "up", "select", "down", "down", "select")
  same(text(E.Menu.list()), "187:1 700:3 200:1 215:4 186:2", "Leftovers and King's Rock swapped")
  press(game, "left")
  U.wait(30)
  press(game, "select", "down", "a")
  same(text(E.Menu.list()), "22:12 13:5 86:6 44:2 201:1", "the two Potions swapped")
  same(stored(), "22:12 187:1 13:5 700:3 86:6 200:1 44:2 215:4 201:1 186:2", "stored among the rest")
  press(game, "right")
  U.wait(30)
  press(game, "up", "up", "up", "up", "select", "down", "a")
  same(text(E.Menu.list()), "700:3 187:1 200:1 215:4 186:2", "King's Rock and Muscle Band swapped")
  shut()
end

-- Left and right go round the six, and the Berries open where they are.
local function checkRound(game)
  local seen = {}
  open({ pocket = "ITEMS" })
  for i = 1, 6 do
    press(game, "right")
    U.wait(30)
    seen[i] = E.Menu.currentPocket()
    if i > 1 then shot(game, "round_" .. i) end
  end
  same(table.concat(seen, " "), HELD .. " POKE_BALLS TM_CASE BERRY_POUCH KEY_ITEMS ITEMS", "right goes round")
  press(game, "left")
  same(E.Menu.currentPocket(), "KEY_ITEMS", "and left")
  shut()
  open({ location = "blender" })
  same(E.Menu.currentPocket(), "BERRY_POUCH", "the blender opens the Berries")
  shut()
end

local function checkMove(game)
  open({ pocket = HELD })
  press(game, "up", "up", "up", "up", "up", "select", "down", "down", "down", "select")
  same(text(E.Menu.list()), "700:3 187:1 200:1 215:4 186:2", "Leftovers moved two places down")
  press(game, "left", "select", "down", "down", "a")
  same(text(E.Menu.list()), "22:12 13:5 86:6 44:2 201:1", "Potion moved one place down")
  press(game, "select", "down", "b")
  same(stored(), "22:12 700:3 13:5 187:1 86:6 200:1 44:2 215:4 201:1 186:2", "stored among the rest")
  shut()
end

local function choose(game, action)
  for i, name in ipairs(E.Menu.ACTIONS) do
    if name == action then
      if isKanto or E.Menu._location then
        for _ = 2, i do press(game, "down") end
      else
        press(game, unpack(({ USE = {}, GIVE = { "right" }, TOSS = { "down" } })[action]))
      end
      break
    end
  end
  press(game, "a")
end

local function checkToss(game)
  open({ pocket = HELD })
  E.Menu.cursor = 1
  press(game, "a")
  choose(game, "TOSS")
  same(E.Menu.mode, "toss", "TOSS asks how many")
  press(game, "up", "a", "a", "a")
  same(text(E.Menu.list()), "700:1 187:1 200:1 215:4 186:2", "two Muscle Bands tossed")
  shut()
end

local function checkSell(game)
  local money = E.session.money
  open({ location = "shop", pocket = HELD })
  E.Menu.cursor = 4
  for _ = 1, 40 do
    press(game, "a")
    if E.Menu.mode == "list" and text(E.Menu.list()):find("215:3") then break end
  end
  same(text(E.Menu.list()), "700:1 187:1 200:1 215:3 186:2", "one Charcoal sold")
  check(tonumber(E.session.money) ~= tonumber(money), "and paid for")
  shut()
end

local function checkStore(game)
  open({ location = "itempc", pocket = "ITEMS" })
  if isRuby then
    press(game, "right")
    U.wait(30)
    same(E.Menu.currentPocket(), HELD, "the PC goes to it too")
  else
    same(#E.Menu.list(), 10, "the PC shows both kinds in ITEMS")
  end
  for i, row in ipairs(E.Menu.list()) do
    if E.Items.toNumericId(row.id) == 215 then E.Menu.cursor = i end
  end
  shot(game, "5_pc")
  press(game, "a", "up", "a", "a")
  U.wait(30)
  same(text(E.Menu.list(HELD)), "700:1 187:1 200:1 215:1 186:2", "two Charcoals stored")
  shut()
end

-- GIVE, from the party's own menu.
local function checkGive(game)
  E.PartyMenu.show(E.session.party, { session = E.session, bag = E.session.bag })
  U.wait(50)
  press(game, "a")
  for _ = 1, 8 do
    if E.Menu.open then break end
    local rows = E.PartyMenu.ACTIONS or {}
    local label = rows[E.PartyMenu.actionCursor]
    label = type(label) == "table" and (label.id or label.action or label.label) or label
    press(game, (label == "ITEM" or label == "GIVE") and "a" or "down")
  end
  U.wait(50)
  same(E.Menu.open and E.Menu.currentPocket(), HELD, "GIVE opens the bag on it")
  shot(game, "6_give")
  E.Menu.cursor = 3
  press(game, "a")
  if not isRuby then   -- they give at once
    choose(game, "GIVE")
    U.wait(60)
    press(game, "a", "a")
  end
  for _ = 1, 30 do
    if not (E.Menu.open or E.PartyMenu.open) then break end
    press(game, "b")
  end
  same(E.Items.toNumericId(E.session.party[1].heldItem or E.session.party[1].item or 0), 200, "holds Leftovers")
  check(not (E.Menu.open or E.PartyMenu.open), "and back out of the party")
end

-- The lessons press right a number of times, counting the games' own
-- pockets.  Only Kanto opens the bag for them.
local function checkLesson()
  local before, result = stored(), nil
  E.Menu.showPokedude(E.session.bag, { session = E.session, plan = "catching",
    onItem = function(id) result = id end, onCancel = function() result = "cancel" end })
  local order, last = table.concat(E.Items.BAG_POCKET_ORDER, " "), nil
  for _ = 1, 1500 do
    if result then break end
    last = E.Menu.currentPocket()
    U.wait(1)
  end
  check(not order:find(HELD), "a catching lesson has the game's pockets: " .. order)
  same(result, 4, "it ends on a POKé BALL")
  same(last, "POKE_BALLS", "in its pocket")
  same(stored(), before, "the bag is as it was")
  E.Fade.clear()
  shut()
  open()
  same(#E.Menu.list(HELD), 4, "the pocket is back")
  shut()
end

local function checkTeachyTv()
  local before, seen = stored(), {}
  open({ pocket = "KEY_ITEMS" })
  local at = E.Menu.pocketIdx
  shut()
  E.Tv._session, E.Tv.open = E.session, true
  E.Tv.openPokedudeBag(require("src.core.game3.teachy_tv").SCRIPT.REGISTER)
  for _ = 1, 1500 do
    if E.Tv.bagDemo.finished then break end
    seen[E.Menu.currentPocket()] = true
    U.wait(1)
  end
  check(seen.KEY_ITEMS and not seen[HELD], "the Teachy TV's lesson goes from ITEMS to KEY ITEMS")
  E.Tv.open, E.Tv.suspended = false, false
  require("src.ui.game3.stack").pop("teachy_tv")
  same(stored(), before, "the bag is as it was")
  open()
  same(E.Menu.pocketIdx, at, "and opens where it was left")
  shut()
end

local function note() return ("%s/%s_held_bag.txt"):format(dir, version) end

local function first(game)
  E.Party.giveMon(E.session, 25, 20)
  for _, row in ipairs(BAG) do E.Bag.add(E.session.bag, row[1], row[2]) end
  E.session.money = 3000
  checkShown(game)
  if isRuby then
    checkSwap(game)
    checkRound(game)
  else
    checkMove(game)
  end
  checkToss(game)
  checkSell(game)
  checkStore(game)
  checkGive(game)
  if isKanto then
    checkLesson()
    checkTeachyTv()
  end
  local out = assert(io.open(note(), "w"))
  out:write(stored())
  out:close()
end

local function again()
  local file = assert(io.open(note(), "r"))
  local before = file:read("*a")
  file:close()
  same(stored(), before, "every item is there")
  same(E.session.bag.pockets[HELD], nil, "no pocket of ours in the save")
  open()
  same(#E.Menu.list("ITEMS"), phase == 2 and 9 or 5, phase == 2 and "ITEMS shows them all" or "split again")
  shut()
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction(phase > 1 and { action = "continue" } or { action = "new_game", name = "ADV" })
  -- Kanto tells the last quests first.
  local Runtime = require("src.core.game3.runtime")
  for _ = 1, 200 do
    U.wait(10)
    if phase > 1 and not Runtime.getSession() then U.tap(game, "b") end
    if Runtime.getSession() then break end
  end
  U.wait(300)
  load()
  local ok, err = pcall(phase > 1 and again or first, game)
  if not ok then check(false, "error: " .. tostring(err)) end
  check(game:saveGame(), "saved")
  U.wait(60)
  print(("ADV %s phase %d: %d/%d checks passed"):format(version, phase, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
