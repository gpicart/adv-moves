-- REUSABLE TMS in the shops: a TM that is not used up is needed once.  One
-- the player has, in the bag or in the PC, is not sold again, and of any
-- other the clerk sells one without asking how many.  The same with what is
-- given for coins.  Off with the option, asked on every call.
local OneTm = {}

OneTm.HAVE = "You already have that TM, and\nit can be used again and again."
OneTm.KEY, OneTm.NATIVE = "adv_learn:have_tm", 0x7AD0200
local RESULT, SPEAK, EQUAL = 0x800D, 4, 1

-- `env`: ItemsData, on().
local function isOurs(env, id)
  return id ~= nil and env.on() and env.ItemsData.isTm(id) and not env.ItemsData.isHm(id)
end

-- Whether the player needs no other: `env` also: Bag, session(), stored(session)
-- -> the PC's items.
function OneTm.isOwned(env, id)
  if not isOurs(env, id) then return false end
  local session = env.session()
  if not session then return false end
  if session.bag and env.Bag.get(session.bag, id) > 0 then return true end
  local number = env.ItemsData.toNumericId(id)
  for _, slot in ipairs(env.stored(session)) do
    if env.ItemsData.toNumericId(slot.id) == number and (tonumber(slot.qty) or 0) > 0 then return true end
  end
  return false
end

-- The engine has two shops in one table: FireRed and LeafGreen's goes by
-- `mode`; that of Hoenn's games, which hangs from `_rse`, by `state`.
local function underCursor(shop)
  if shop._rse then
    if shop.state ~= "list" or shop._martType ~= "NORMAL" then return nil end
    return shop._items[shop.scroll + shop.row + 1]
  end
  return shop.mode == "buy" and shop._items[shop.cursor] or nil
end

local function asksHowMany(shop)
  if shop._rse then return shop.state == "qty" and shop._itemId end
  return shop.mode == "buy_qty" and shop._pending and shop._pending.id
end

local function refuse(shop, id)
  shop._status = OneTm.HAVE
  if shop._rse then
    shop._itemId, shop.state = id, "msg"
    shop._after = function() shop.state = "list" end
  else
    shop._pending, shop.mode = nil, "buy_msg"
  end
end

local ONLY_A = {
  wasPressed = function(_, button) return button == "a" end,
  isDown = function() return false end,
}

-- `env` also: ShopMenu, Patch, sound().
function OneTm.installShops(env)
  local shop = env.ShopMenu
  env.Patch.wrap(shop, "handleInput", "adv_learn.onetm", function(original, input, ...)
    if not shop.open or shop._fading then return original(input, ...) end
    local id = input:wasPressed("a") and underCursor(shop)
    if id and OneTm.isOwned(env, id) then
      env.sound()
      return refuse(shop, id)
    end
    local out = original(input, ...)
    local asked = asksHowMany(shop)
    if asked and isOurs(env, asked) then original(ONLY_A) end
    return out
  end)
end

-- Where a script that takes coins looks for room for its prize, or nil.
local function prizeAt(rows)
  local takesCoins = false
  for at, row in ipairs(rows) do
    if row.op == "checkcoins" then takesCoins = true end
    if takesCoins and row.op == "checkitemspace" then return at end
  end
end

-- Where the script goes once the prize is given: back to the list.
local function goesOn(rows)
  for at = #rows, 1, -1 do
    if rows[at].op == "goto" then return rows[at] end
  end
  return { op = "end" }
end

local function askFirst(bundle, key, rows, at)
  local refusal = OneTm.KEY .. ":" .. key
  bundle.scripts[refusal] = {
    { op = "loadword", 0, OneTm.KEY }, { op = "callstd", SPEAK }, goesOn(rows), { op = "end" },
  }
  local asking = {
    { op = "setorcopyvar", RESULT, rows[at][1] }, { op = "callnative", OneTm.NATIVE },
    { op = "compare_var_to_value", RESULT, 1 }, { op = "goto_if", EQUAL, refusal },
  }
  for i, row in ipairs(asking) do table.insert(rows, at + i - 1, row) end
end

-- The prizes for coins of the scripts of `bundle`; how many.
function OneTm.writePrizes(bundle, toText)
  local found = {}
  for key, rows in pairs(bundle.scripts) do
    local at = type(rows) == "table" and prizeAt(rows)
    if at then found[#found + 1] = { key, rows, at } end
  end
  bundle.text[OneTm.KEY] = toText(OneTm.HAVE)
  for _, prize in ipairs(found) do askFirst(bundle, unpack(prize)) end
  return #found
end

-- `env` also: Natives, getVar(ctx, var), setVar(ctx, var, value), bundle(),
-- toText(s).  Returns what to call on every map: a bundle is written once.
function OneTm.installPrizes(env)
  env.Natives.ALLOW["native:" .. OneTm.NATIVE] = function(ctx)
    env.setVar(ctx, RESULT, OneTm.isOwned(env, env.getVar(ctx, RESULT)) and 1 or 0)
    return false
  end
  local written
  return function()
    local bundle = env.bundle()
    if not bundle or bundle == written then return end
    written = bundle
    OneTm.writePrizes(bundle, env.toText)
  end
end

return OneTm
