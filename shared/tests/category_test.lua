-- Who answers a move's category (shared/Category.lua): run from the
-- repository's root with luajit shared/tests/category_test.lua.
package.path = "./?.lua;" .. package.path
local Category = require("shared.Category")
local t = require("shared.tests.kit").new()
local check = t.check

for name, id in pairs(Category.TYPE_ID) do
  check((Category.byType(id) == "physical") == (id <= 8), "the type rule for " .. name)
end
check(Category.byType(18) == "special", "a type past the game's is special")

local ROWS = { CRUNCH = { power = 80, type = 17 }, TACKLE = { power = 40, type = 0 }, CHARM = { power = 0, type = 0 } }
local split
local category = Category.asker(function(id) return id == "adv_split" and split or nil end,
  function(id) return assert(ROWS[id], "no such move") end)

check(category("CRUNCH") == "special" and category("TACKLE") == "physical", "without Advance Split: by type")
check(category("CHARM") == "status", "no power: status")
check(category("SURF") == nil, "a move the game lacks")
split = { exports = {} }
check(category("CRUNCH") == "special", "there, but not loaded yet: by type")
split.exports.category = function(id) return id == "CRUNCH" and "physical" or nil end
check(category("CRUNCH") == "physical", "with it: its answer")
t.finish()
