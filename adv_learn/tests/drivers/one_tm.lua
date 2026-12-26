-- Driver: one of each TM while they are reusable, in a real Gen 3 game
-- (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_learn/tests/drivers/one_tm.lua [<extra mods>...]
-- Buys a TM in a shop, is refused another with one in the bag and with one in
-- the PC, buys two with the option off; the same with a TM for coins in every
-- Game Corner's script.  Pictures in POKEPORT_SHOT_DIR.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR")
local fails, checks, G, E, session = 0, 0, nil, {}, nil
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
  return cond
end

local TM, NEW_TM, POTION, MONEY, COINS = 293, 751, 13, 50000, 9000

local function load()
  for name, path in pairs({ Runtime = "src.core.game3.runtime", Bag = "src.core.game3.bag",
    OneTm = "mods.adv_learn.src.OneTm",
    Shop = "src.ui.game3.shop_menu", Space = "src.core.game3.scripting.space", Storage = "src.core.game3.storage",
    ItemsData = "src.core.game3.items_data" }) do E[name] = require(path) end
  session = E.Runtime.getSession()
end

local function option(on)
  G.mods.modOptions.adv_learn = G.mods.modOptions.adv_learn or {}
  G.mods.modOptions.adv_learn.tms = on
end
local function count(id) return E.Bag.get(session.bag, id) end
local function reset()
  session.bag, session.money, session.coins = E.Bag.new(), MONEY, COINS
  E.Storage.ensure(session).items = {}
end
local function shot(name)
  if dir then U.still(G, ("%s/%s_one_tm_%s.png"):format(dir, version, name)) end
end
local function press(button) U.tap(G, button); U.wait(20) end
local function state() return E.Shop._rse and E.Shop.state or E.Shop.mode end
local function is(name)
  return state() == ({ list = { "buy", "list" }, many = { "buy_qty", "qty" }, yes = { "buy_confirm", "confirm" },
    says = { "buy_msg", "msg" } })[name][E.Shop._rse and 2 or 1]
end

local function openList(items)
  E.Shop.show({ session = session, items = items, onClose = function() end })
  U.wait(20)
  press("a")
  U.wait(60)
  check(is("list"), "the list of what is sold")
end

local function buyOne(id)
  local before = session.money
  press("a")
  check(is("yes"), "a TM: YES or NO, without how many")
  press("a")
  check(count(id) == 1 and session.money == before - E.ItemsData.info(id).price, "one is bought")
  for _ = 1, 4 do if not is("list") then press("a") end end
end

local function refused(id, where)
  local before, had = session.money, count(id)
  press("a")
  check(is("says") and E.Shop._status == E.OneTm.HAVE, "not another with one in the " .. where)
  shot("shop_" .. where)
  press("a")
  check(is("list") and session.money == before and count(id) == had, "back to the list, nothing bought")
end

local function shop(id)
  reset()
  openList({ id, POTION })
  buyOne(id)
  refused(id, "bag")
  E.Bag.remove(session.bag, id, 1)
  E.Storage.ensure(session).items = { { id = id, qty = 1 } }
  refused(id, "pc")
  option(false)
  press("a")
  press("up")
  check(is("many") and E.Shop.qty == 2, "option off: as many as one likes")
  press("b")
  option(true)
  press("down")
  press("a")
  check(is("many"), "how many Potions")
  press("b")
  E.Shop.close()
  U.wait(30)
end

-- The scripts that give a TM for coins, by the row that asks for ours.
local function prizes()
  local out = {}
  for key, rows in pairs(E.Space.bundle.scripts) do
    for at, row in ipairs(type(rows) == "table" and rows or {}) do
      local asked = row.op == "callnative" and row[1] == E.OneTm.NATIVE and rows[at - 1][2]
      if asked and (asked >= 0x4000 or E.ItemsData.isTm(asked)) then out[#out + 1] = { key = key, item = asked } end
    end
  end
  return out
end

local function ask(prize)
  local Flags = require("src.core.game3.scripting.flags")
  if prize.item >= 0x4000 then
    Flags.setVar(E.Space.getStore(), nil, prize.item, TM)
    Flags.setVar(E.Space.getStore(), nil, prize.item + 1, 100)
  end
  E.Space.startScript(prize.key)
  U.wait(120)
end

local function leaveScript()
  for _ = 1, 60 do
    if not E.Space.vm:isRunning() then return end
    U.tap(G, "b")
    U.wait(8)
  end
  check(false, "the script ends")
end

local function prizeOnce(prize, index)
  local id = prize.item >= 0x4000 and TM or prize.item
  reset()
  ask(prize)
  leaveScript()
  local left = session.coins
  check(count(id) == 1 and left < COINS, ("TM %d for coins"):format(id))
  ask(prize)
  if index == 1 then shot("coins") end
  leaveScript()
  check(count(id) == 1 and session.coins == left, ("TM %d: not another"):format(id))
  option(false)
  ask(prize)
  leaveScript()
  check(count(id) == 2, "option off: another")
  option(true)
end

local function play()
  load()
  option(true)
  shop(TM)
  if E.ItemsData.info(NEW_TM) then shop(NEW_TM) end
  local list = prizes()
  local sea = G.mods.exports.adv_across_the_sea
  local own = (version == "firered" or version == "leafgreen") and 1 or 5
  check(#list == own + (sea and 1 or 0),
    #list .. " prizes for coins")
  for index, prize in ipairs(list) do prizeOnce(prize, index) end
  check(G.mods.exports.adv_learn.ownsTm(NEW_TM) == false, "exports.ownsTm")
end

return function(game)
  G = game
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  local ok, err = pcall(play)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
