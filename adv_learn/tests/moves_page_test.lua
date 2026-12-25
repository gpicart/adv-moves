-- The Pokedex's moves page (src/MovesPage.lua, DexFrlg.lua, DexRse.lua) on
-- stand-in data.  The real screens are the driver's job
-- (tests/drivers/dexmoves.lua).
package.path = "./?.lua;" .. package.path
local MovesPage = require("adv_learn.src.MovesPage")
local DexFrlg = require("adv_learn.src.DexFrlg")
local DexRse = require("adv_learn.src.DexRse")

local failures, checks = 0, 0
local function check(ok, msg)
  checks = checks + 1
  if not ok then failures = failures + 1; print("FAIL " .. msg) end
end

local MOVES = {
  [33] = { type = 0, power = 40, accuracy = 100 },
  [45] = { type = 0, power = 0, accuracy = 0 },
  [67] = { type = 1, power = 1, accuracy = 90 },
}
local env = {
  learnset = function() return { { 1, 33 }, { 7, 45 }, { level = 20, move = 67 } } end,
  move = function(id) return MOVES[id] end,
  moveName = function(id) return "M" .. id end,
  speciesName = function() return "MON" end,
  typeName = function(id) return "T" .. id end,
  category = function() return "physical" end,
}

local function testRows()
  local page = MovesPage.open(env, 1)
  local r = page.rows
  check(page.title == "MON MOVES" and #r == 3, "one row per move")
  check(r[1].level == " --" and r[2].level == "  7" and r[3].level == " 20", "level 1 is --")
  check(r[1].power == " 40" and r[2].power == " --" and r[3].power == " --", "no fixed power is --")
  check(r[1].accuracy == "100" and r[2].accuracy == " --", "a move that cannot miss is --")
  check(r[3].name == "M67" and r[3].type == "T1" and r[3].category == "physical", "name, type, category")
end

local function testScroll()
  local page = { first = 1, rows = {} }
  for i = 1, 20 do page.rows[i] = {} end
  check(not MovesPage.scroll(page, -1) and page.first == 1, "stops at the top")
  check(MovesPage.scroll(page, 1) and page.first == 2, "one row down")
  check(MovesPage.scroll(page, 99) and page.first == 13, "stops with the last row on screen")
  local short = { first = 1, rows = { {}, {} } }
  check(not MovesPage.scroll(short, 1), "a short list does not move")
  local function key(k) return function(q) return q == k end end
  check(MovesPage.delta(key("down")) == 1 and MovesPage.delta(key("left")) == -8
    and MovesPage.delta(key("a")) == 0, "keys to rows")
end

local function testHints()
  check(DexFrlg.controls("{A_BUTTON}CANCEL {B_BUTTON}PREVIOUS DATA")
    == "{A_BUTTON}MOVES {B_BUTTON}PREVIOUS DATA", "page 2 names the moves page")
  check(DexFrlg.pageLabel("Page 1/ 2") == "Page 1/ 3", "the page count goes up")
  check(DexFrlg.pageLabel("GRASSLAND") == "GRASSLAND", "other headers stay")
end

-- The places seen pressing `key` five times, as DexRse.move and the cart
-- play it together, from `tab`, `selected`.
local function walk(bar, tab, selected, key)
  local seen = {}
  for _ = 1, 5 do
    seen[#seen + 1] = tab and "MOVES" or selected
    local new, pass = DexRse.move(bar, tab, selected, key)
    if new == nil then new, pass = false, true end
    if pass then selected = math.max(0, math.min(3, selected + (key == "right" and 1 or -1))) end
    tab = new
  end
  return table.concat(seen, " ")
end

local function testTabs()
  local E, R = DexRse.BARS.emerald, DexRse.BARS.rs
  check(walk(E, false, 0, "right") == "0 1 2 MOVES 3", "Emerald: AREA CRY SIZE MOVES CANCEL")
  check(walk(E, false, 3, "left") == "3 MOVES 2 1 0", "Emerald: back the same way")
  check(walk(R, false, 1, "right") == "1 2 3 MOVES MOVES", "Ruby/Sapphire: MOVES is the last")
  check(walk(R, true, 3, "left") == "MOVES 3 2 1 0", "Ruby/Sapphire: back to SIZE")
  for name, limit in pairs({ emerald = 240, rs = 184 }) do
    local bar = DexRse.BARS[name]
    local last = DexRse.tabCuts(bar, 3, 4)[3]
    check(last[3] + last[2] <= limit, name .. ": five tabs fit")
  end
end

testRows()
testScroll()
testHints()
testTabs()
print(("moves_page: %d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
