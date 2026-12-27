-- What the second clerk says and does: greets as the game's clerks, asks
-- what the player wants, opens that list and, on closing it, asks again.
local ShopScript = {}

ShopScript.KEY = "adv_items:clerk"
ShopScript.MENU = 7090                  -- our own number for the question's menu
local RESULT = 0x800D                   -- the variable a menu answers in
local AGAIN = "Anything else?"

local MENU_KEY, AGAIN_KEY = ShopScript.KEY .. ":menu", ShopScript.KEY .. ":again"

-- The key of a list, for the script and for the mart: 1 to 4.
function ShopScript.listKey(index) return ShopScript.KEY .. ":" .. index end

local TALK = { lock = true, faceplayer = true, message = true, waitmessage = true,
  loadword = true, callstd = true, release = true, ["end"] = true }

local function copyOf(row)
  local own = {}
  for k, v in pairs(row) do own[k] = v end
  return own
end

-- FireRed and LeafGreen's scripts open with a check of the Mystery Gift
-- questionnaire that jumps away: not a condition of the shop's.
local function lockOf(rows)
  for i, row in ipairs(rows) do
    if row.op == "lock" then return i end
  end
end

-- The greeting and the goodbye of a clerk of the game: what comes before
-- and after the list.  Only a script without conditions will do (Viridian's
-- clerk has a parcel to hand over); nil for the others.
function ShopScript.manners(rows)
  local hello, bye, sells = {}, {}, false
  for i = rows and lockOf(rows) or math.huge, rows and #rows or 0 do
    local row = rows[i]
    if row.op == "goto_if" or row.op == "goto" then return nil end
    if row.op == "pokemart" then sells = true
    elseif TALK[row.op] then table.insert(sells and bye or hello, copyOf(row)) end
  end
  if sells then return hello, bye end
end

-- The question: a list each, and CANCEL or B say goodbye.
local function menuRows(count, bye)
  local rows = { { op = "multichoice", 0, 0, ShopScript.MENU, 0 } }
  for i = 1, count do
    rows[#rows + 1] = { op = "compare_var_to_value", RESULT, i - 1, var = RESULT, value = i - 1 }
    rows[#rows + 1] = { op = "goto_if", cond = 1, target = ShopScript.listKey(i) }
  end
  for _, row in ipairs(bye) do rows[#rows + 1] = row end
  return rows
end

local function listRows(key)
  return {
    { op = "pokemart", key, items = key, ptr = key },
    { op = "message", AGAIN_KEY, ptr = AGAIN_KEY }, { op = "waitmessage" },
    { op = "goto", target = MENU_KEY },
  }
end

-- Puts the scripts and the text in a game's bundle; `rows` is the script of
-- a clerk of the game.  False when that one will not do.
function ShopScript.write(bundle, rows, count, toText)
  local hello, bye = ShopScript.manners(rows)
  if not hello then return false end
  hello[#hello + 1] = { op = "goto", target = MENU_KEY }
  bundle.text[AGAIN_KEY] = toText(AGAIN)
  bundle.scripts[ShopScript.KEY] = hello
  bundle.scripts[MENU_KEY] = menuRows(count, bye)
  for i = 1, count do bundle.scripts[ShopScript.listKey(i)] = listRows(ShopScript.listKey(i)) end
  return true
end

return ShopScript
