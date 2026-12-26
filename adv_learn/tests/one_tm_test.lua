-- One of each TM while they are reusable (src/OneTm.lua), on stand-in shops
-- and scripts.  The real ones are the driver's job (tests/drivers/one_tm.lua).
package.path = "./?.lua;" .. package.path
local OneTm = require("adv_learn.src.OneTm")
local Patch = require("adv_learn.src.shared.Patch")
local t = require("shared.tests.kit").new()
local check = t.check

local TM, OTHER, HM, POTION = 293, 294, 339, 13

local function input(button) return { wasPressed = function(_, b) return b == button end } end

-- `on`, `bag` and `pc` are the test's to change.
local function world()
  local w = { on = true, bag = {}, pc = {}, sounds = 0 }
  w.env = {
    ItemsData = { isTm = function(id) return id >= 289 end, isHm = function(id) return id >= HM end,
      toNumericId = tonumber },
    Bag = { get = function(bag, id) return bag[id] or 0 end },
    Patch = Patch, on = function() return w.on end,
    session = function() return { bag = w.bag } end, stored = function() return w.pc end,
    sound = function() w.sounds = w.sounds + 1 end,
  }
  return w
end

local function testOwned()
  local w = world()
  check(not OneTm.isOwned(w.env, TM), "a TM the player has not")
  w.bag[TM] = 1
  check(OneTm.isOwned(w.env, TM), "in the bag")
  w.bag, w.pc = {}, { { id = POTION, qty = 1 }, { id = TM, qty = 1 } }
  check(OneTm.isOwned(w.env, TM), "in the PC")
  check(not OneTm.isOwned(w.env, OTHER), "another TM")
  w.bag = { [POTION] = 3, [HM] = 1 }
  check(not OneTm.isOwned(w.env, POTION) and not OneTm.isOwned(w.env, HM), "neither a Potion nor an HM")
  w.on = false
  check(not OneTm.isOwned(w.env, TM), "option off")
end

-- FireRed's shop when `rse` is nil, or Hoenn's: A on the list asks how many,
-- and then for a yes.
local function newShop(rse)
  local shop = { open = true, _rse = rse, _martType = "NORMAL", _items = { TM, POTION },
    mode = "buy", cursor = 1, state = "list", scroll = 0, row = 0 }
  function shop.handleInput(pressed)
    if not pressed:wasPressed("a") then return end
    if rse then
      if shop.state == "list" then shop.state, shop._itemId = "qty", shop._items[shop.row + 1]
      elseif shop.state == "qty" then shop.state = "confirm" end
    elseif shop.mode == "buy" then shop.mode, shop._pending = "buy_qty", { id = shop._items[shop.cursor] }
    elseif shop.mode == "buy_qty" then shop.mode = "buy_confirm" end
  end
  return shop
end

local function testShop(rse, asks, confirms, says)
  local w, shop = world(), newShop(rse)
  local name = rse and "Hoenn: " or "Kanto: "
  local function state() return rse and shop.state or shop.mode end
  local function back() shop.state, shop.mode, shop._status = "list", "buy", nil end
  w.env.ShopMenu = shop
  OneTm.installShops(w.env)
  shop.handleInput(input("a"))
  check(state() == confirms, name .. "one TM, without asking how many")
  back()
  shop.row, shop.cursor = 1, 2
  shop.handleInput(input("a"))
  check(state() == asks, name .. "how many Potions")
  back()
  shop.row, shop.cursor, w.bag = 0, 1, { [TM] = 1 }
  shop.handleInput(input("down"))
  check(shop._status == nil, name .. "the arrows go on")
  shop.handleInput(input("a"))
  check(state() == says and shop._status == OneTm.HAVE and w.sounds == 1, name .. "not a second one")
  if rse then shop._after(); check(state() == "list", name .. "back to the list") end
  back()
  w.on = false
  shop.handleInput(input("a"))
  check(state() == asks, name .. "option off: how many TMs")
end

local function testPrizes()
  local back = { op = "goto", "list" }
  local prize = { { op = "checkcoins", 0x4001 }, { op = "checkitemspace", TM, 1 }, { op = "removecoins", 10 }, back }
  local gift = { { op = "checkitemspace", TM, 1 }, { op = "additem", TM, 1 } }
  local bundle = { text = {}, scripts = { prize = prize, gift = gift } }
  local w, var = world(), nil
  w.env.Natives, w.env.bundle = { ALLOW = {} }, function() return bundle end
  w.env.toText = function(words) return "text:" .. words end
  w.env.getVar = function() return var end
  w.env.setVar = function(_, _, value) var = value end
  local enter = OneTm.installPrizes(w.env)
  enter()
  enter()
  check(#prize == 8 and prize[2].op == "setorcopyvar" and prize[2][2] == TM and prize[6].op == "checkitemspace",
    "asked once, before looking for room")
  check(#gift == 2, "a gift is left alone")
  local refusal = bundle.scripts[prize[5][2]]
  check(refusal[3] == back and bundle.text[refusal[1][2]] == "text:" .. OneTm.HAVE, "says so and goes back to the list")
  local ask = w.env.Natives.ALLOW["native:" .. OneTm.NATIVE]
  var = TM
  ask()
  check(var == 0, "the prize goes on")
  w.bag[TM], var = 1, TM
  ask()
  check(var == 1, "or not")
end

testOwned()
testShop(nil, "buy_qty", "buy_confirm", "buy_msg")
testShop({}, "qty", "confirm", "msg")
testPrizes()
t.finish()
