-- The category mark (src/Mark.lua) on stand-ins for the battle screen: the
-- "TYPE/" label becomes a blank of its own width only while the move box
-- draws, the mark is drawn once there, and Ruby/Sapphire (no label) move the
-- type's name right instead.  The real screen is the driver's job
-- (tests/drivers/mark.lua).
package.path = "./?.lua;" .. package.path
local Mark = require("adv_split.src.Mark")
local Art = require("adv_split.src.shared.CategoryMark")
local Patch = require("adv_split.src.shared.Patch")

local failures, checks = 0, 0
local function check(ok, msg)
  checks = checks + 1
  if not ok then failures = failures + 1; print("FAIL " .. msg) end
end

-- Every mark: 8 rows of 16, only known colour letters.
for cat, rows in pairs(Art.MARKS) do
  check(#rows == Mark.H, cat .. " has 8 rows")
  for i, line in ipairs(rows) do
    check(#line == Mark.W, ("%s row %d is 16 wide"):format(cat, i))
    for c in line:gmatch(".") do
      check(c == "." or Art.COLORS[c] ~= nil, ("%s row %d: colour %s"):format(cat, i, c))
    end
  end
end

check(Mark.blank(22) == string.char(0xFC, 0x11, 22), "blank is the GBA pen advance")
check(Mark.blank(-4) == string.char(0xFC, 0x11, 0), "blank never goes back")

-- A love.graphics stand-in that counts pixels.
local pixels, colourBack
local G = {
  _c = { 1, 1, 1, 1 },
  getColor = function() return 0.5, 0.5, 0.5, 1 end,
  setColor = function(r, g, b, a) colourBack = { r, g, b, a } end,
  rectangle = function() pixels = pixels + 1 end,
}
pixels = 0
check(Mark.draw(G, "physical", 0, 0) == true, "draws physical")
check(pixels == 16 * 8 - 4, "every pixel but the four corners: " .. pixels)
check(colourBack[1] == 0.5, "the colour is put back")
check(Mark.draw(G, nil, 0, 0) == false, "no category, no mark")
check(Mark.mark("special") ~= nil and Mark.mark("nope") == nil, "rows for other mods")

-- The battle screen stand-in.
local layout = "frlg"
local Ui = { _mode = "menu", _moveIndex = 1 }
local mon = { moves = { 247, 242, 0, 95 } }
Ui.activeBattlerObject = function() return { mon = mon } end
local seen = {}
Ui.draw = function()
  seen.label = Ui._RomText.plain(Mark.LABEL)
  seen.name = Ui._Types.name(7)
  seen.other = Ui._RomText.plain("gText_MoveInterfacePP")
end
local failPlain = false
local RomText = { plain = function(key)
  if failPlain then error("boom") end
  return key == Mark.LABEL and "TYPE/" or "PP"
end }
local Types = { name = function() return "GHOST" end }
Ui._RomText, Ui._Types = RomText, Types
local Chrome = {
  layout = function() return layout end,
  WIN = { PP = 7, MOVE_TYPE = 10 },
  textOrigin = function() return 170, 137 end,
}
local measured
local Font = { measure = function(text, opts) measured = opts; return #text * 4 + 2 end }
local CATS = { [247] = "special", [242] = "physical", [95] = "status" }
local draws
local on = true
Mark.install({
  Ui = Ui, RomText = RomText, Types = Types, Chrome = Chrome,
  font = function() return Font end,
  category = function(mv) return CATS[mv] end,
  on = function() return on end,
  Patch = Patch,
  graphics = function() return G end,
})
local draw = Mark.draw
Mark.draw = function(_, cat, x, y) draws[#draws + 1] = { cat = cat, x = x, y = y }; return true end

local function frame()
  draws = {}; seen = {}
  Ui.draw()
end

frame()
check(seen.label == "TYPE/" and #draws == 0, "action menu: label untouched, no mark")

Ui._mode = "moves"
frame()
check(seen.label == Mark.blank(22), "move box: TYPE/ is a blank of its width (22)")
check(measured and measured.small == true, "FireRed measures the small font")
check(#draws == 1 and draws[1].cat == "special", "one special mark")
check(draws[1].x == 168 and draws[1].y == 138 + Mark.DY, "in the label's place, on the PP column")
check(seen.name == "GHOST" and seen.other == "PP", "name and PP untouched")

Ui._moveIndex = 2; frame()
check(draws[1] and draws[1].cat == "physical", "Crunch: physical")
Ui._moveIndex = 4; frame()
check(draws[1] and draws[1].cat == "status", "Hypnosis: status")
Ui._moveIndex = 3; frame()
check(seen.label == "TYPE/" and #draws == 0, "empty slot: nothing")
Ui._moveIndex = 1; Ui._swap = { cursor = 0 }; frame()
check(seen.label == "TYPE/" and #draws == 0, "while swapping: nothing")
Ui._swap = nil

layout = "emerald"; frame()
check(measured.font == "narrow", "Emerald measures the narrow font")
check(draws[1] and draws[1].x == 170 and draws[1].y == 137 + Mark.DY, "Emerald: on the PP window's column")

layout = "rs"; frame()
check(seen.label == "TYPE/", "Ruby/Sapphire: label untouched")
check(seen.name == Mark.blank(Mark.W + Mark.GAP) .. "GHOST", "Ruby/Sapphire: name moved right")
check(#draws == 1 and draws[1].x == Mark.RS.x, "Ruby/Sapphire: mark before the name")

on = false; frame()
check(seen.name == "GHOST" and #draws == 0, "CATEGORY MARK off: nothing changes")
on = true

-- An error inside the screen's draw goes through and leaves nothing armed:
-- the label asked for outside the draw is the game's own.
layout = "frlg"
Ui._mode = "moves"; Ui._moveIndex = 2
failPlain = true
local ok = pcall(frame)
failPlain = false
check(not ok, "the error goes through")
draws = {}
check(RomText.plain(Mark.LABEL) == "TYPE/" and #draws == 0, "after an error: nothing armed")
Mark.draw = draw

print(("%d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
