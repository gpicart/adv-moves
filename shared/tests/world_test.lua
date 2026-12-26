-- Whose badges count (shared/World.lua), on stand-in engine modules: run from
-- the repository's root with luajit shared/tests/world_test.lua.
package.path = "./?.lua;" .. package.path
local World = require("shared.World")

local failures, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then failures = failures + 1; print("FAIL " .. msg) end
end

package.loaded["src.core.game3.scripting.flags"] = {
  hasBadge = function(_, n) return n == 1 end, countBadges = function() return 1 end,
}
package.loaded["src.core.game3.scripting.space"] = { getStore = function() return {} end }

local rows, badges
local function find(id)
  if id ~= "adv_across_the_sea" or not rows then return nil end
  return { exports = { regions = function() return rows end, badges = badges } }
end
local hasBadge = World.badgeAsker(find)
check(hasBadge(1) and not hasBadge(2), "without the mod: the game's own badges")
check(#World.regions(find) == 0 and #World.regions(nil) == 0, "and no regions")
local function region(own) return { hasBadge = function(n) return n == own end } end
rows = { region(2), region(1) }
check(hasBadge(2) and not hasBadge(1), "with it: those of the region the player is in")
rows = { rows[2], rows[1] }
check(hasBadge(1) and not hasBadge(2), "asked every time")
rows[1].owns = function(map) return map == "HERE" end
rows[2].owns = function(map) return map == "THERE" end
check(World.regionOf(find, "THERE") == rows[2], "a map's region")
local count = World.badgeCounter(find)
check(count() == 1 and World.badgeCounter(nil)() == 1, "a version that says nothing of badges: the game's count")
badges = { has = function(n) return n == 5 end, count = function() return 19 end }
check(count() == 19 and World.badgeCount() == 1, "how many, with Johto's")
check(hasBadge(5) and not hasBadge(1), "and one of the region the player is in, Johto too")
rows = nil
check(count() == 1 and hasBadge(1), "without the mod, the game's again")
check(World.regionOf(find, "THERE") == nil, "none without the mod")

print(("%d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
