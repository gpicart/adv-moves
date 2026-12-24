-- The move table (src/Categories.lua): run from the repository's root with
-- luajit adv_split/tests/categories_test.lua.
package.path = "./?.lua;" .. package.path
local Categories = require("adv_split.src.Categories")

local failures, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then failures = failures + 1; print("FAIL " .. msg) end
end

-- Every entry is a damaging move of the Gen 3 games whose own category
-- differs from its type's: an entry that agrees with its type is redundant.
local count = 0
for num, entry in pairs(Categories.DIFFERENT) do
  count = count + 1
  check(type(num) == "number" and num >= 1 and num <= Categories.COUNT and num % 1 == 0,
    "move number in 1.." .. Categories.COUNT .. ": " .. tostring(num))
  local category, typeName = entry[1], entry[2]
  check(category == "physical" or category == "special", num .. ": category " .. tostring(category))
  local typeId = Categories.TYPE_ID[typeName]
  check(typeId ~= nil and typeName ~= "MYSTERY", num .. ": type " .. tostring(typeName))
  if typeId then
    check(Categories.byType(typeId) ~= category, num .. " agrees with its type " .. typeName)
  end
end
check(count == 54, "54 moves differ from their type, got " .. count)

-- A few by hand.
check(Categories.of(247, 80, 7) == "special", "Shadow Ball is special")
check(Categories.of(242, 80, 17) == "physical", "Crunch is physical")
check(Categories.of(7, 75, 10) == "physical", "Fire Punch is physical")
check(Categories.of(237, 1, 0) == "special", "Hidden Power is special")
check(Categories.of(311, 50, 0) == "special", "Weather Ball is special")
check(Categories.of(53, 95, 10) == "special", "Flamethrower keeps its type's category")
check(Categories.of(89, 100, 4) == "physical", "Earthquake keeps its type's category")
check(Categories.of(14, 0, 0) == "status", "Swords Dance is status")
check(Categories.of(247) == "special", "a listed move answers without its row")
check(Categories.of(53) == nil, "an unlisted move needs its type")
check(Categories.of(nil) == nil, "no move, no answer")

-- The type rule matches the engine's: types 0 to 8 are physical.
for name, id in pairs(Categories.TYPE_ID) do
  local physical = id <= 8
  check((Categories.byType(id) == "physical") == physical, "type rule for " .. name)
end

-- A mod's own category wins.
Categories.register(400, "special")
check(Categories.of(400, 90, 0) == "special", "a registered move")
check(not pcall(Categories.register, 401, "loud"), "an unknown category is refused")

print(("%d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
