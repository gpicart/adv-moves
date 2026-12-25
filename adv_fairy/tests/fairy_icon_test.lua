-- The FAIRY icon (src/FairyIcon.lua): its rows, and which calls get it, on
-- stand-in modules.  The real screens: tests/drivers/fairy_icon.lua.
package.path = "./?.lua;" .. package.path
local Pixels = require("adv_fairy.src.shared.Pixels")
local FairyIcon = require("adv_fairy.src.FairyIcon")
local Patch = require("adv_fairy.src.shared.Patch")

local failures, checks = 0, 0
local function check(ok, msg)
  checks = checks + 1
  if not ok then failures = failures + 1; print("FAIL " .. msg) end
end

local function testRows()
  for name, style in pairs(FairyIcon.STYLES) do
    local rows, known = FairyIcon.rows(name), true
    check(#rows == style.h, name .. ": height")
    for _, line in ipairs(rows) do
      if #line ~= 32 then known = false end
      for c in line:gmatch("[^.]") do known = known and style.colors[c] ~= nil end
    end
    check(known, name .. ": 32 wide, every letter has a colour")
    check(rows[style.top]:sub(1, 1) == "." and rows[style.bottom]:sub(32) == ".", name .. ": round corners")
  end
end

local function testBadges()
  local native, drawn = {}, 0
  local chrome = { drawTypeBadge = function(id) native[#native + 1] = id end }
  Pixels.draw = function() drawn = drawn + 1 end
  FairyIcon.installBadges({ Badges = { chrome }, Patch = Patch, graphics = function() end })
  chrome.drawTypeBadge(18, 0, 0)
  chrome.drawTypeBadge("FAIRY", 0, 0)
  check(drawn == 2 and #native == 0, "FAIRY by number and by name")
  chrome.drawTypeBadge(17, 0, 0)
  chrome.drawTypeBadge("DARK", 0, 0)
  check(drawn == 2 and #native == 2, "the game's own types stay")
end

local function testSheets()
  local contest, got = false, nil
  local sheet = { getDimensions = function() return 32, 368 end }
  local copy = { setFilter = function() end }
  local G = setmetatable({ newCanvas = function() return copy end }, { __index = function() return function() end end })
  local Kit = { image = function() return sheet end }
  local summary = { draw = function() got = Kit.image("rse/summary/move_types.png") end }
  FairyIcon.installSheets({ Kit = Kit, Patch = Patch, graphics = function() return G end,
    Summaries = { { module = summary, contest = function() return contest end } } })
  summary.draw()
  check(got == copy, "the summary draws from the copy with FAIRY")
  contest = true
  summary.draw()
  check(got == sheet, "the contest page from the game's sheet")
  check(Kit.image("rse/summary/move_types.png") == sheet, "other screens too")
end

testRows()
testBadges()
testSheets()
print(("fairy_icon: %d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
