-- The strong moves of the ones that evolve with a stone (src/StoneMoves.lua)
-- over a stand-in engine.  The real game is the driver's job
-- (tests/drivers/stone_moves.lua).
package.path = "./?.lua;" .. package.path
local LineMoves = require("adv_movesets.src.LineMoves")
local StoneMoves = require("adv_movesets.src.StoneMoves")
local Patch = require("adv_movesets.src.shared.Patch")
local t = require("shared.tests.kit").new()
local check = t.check

check(StoneMoves.levelOf(79) == nil and StoneMoves.levelOf(nil) == nil, "a weak move does not wait")
check(StoneMoves.levelOf(80) == 35 and StoneMoves.levelOf(89) == 35, "80 waits for 35")
check(StoneMoves.levelOf(90) == 40 and StoneMoves.levelOf(150) == 40, "90 waits for 40")

-- 1 evolves with a stone into 2; 3 at level 16 into 4, and 4 with a stone
-- into 5; 1 by a trade into 6.
local EVOLUTIONS = {
  [1] = { { method = 7, param = 95, target = 2 }, { method = 5, param = 0, target = 6 } },
  [3] = { { method = 4, param = 16, target = 4 } }, [4] = { { method = 7, param = 98, target = 5 } },
}
-- A move's number is its power too.
local LISTS = {
  [1] = { { 1, 40 }, { 29, 91 }, { 65, 90 } },
  [2] = { { 1, 80 }, { 1, 91 }, { 1, 60 }, { 6, 90 }, { 28, 85 }, { 32, 95 } },
  [3] = { { 31, 85 } }, [4] = { { 1, 80 }, { 34, 85 } }, [5] = { { 1, 85 }, { 12, 120 }, { 16, 100 } },
  [6] = { { 1, 90 } },
}
local Pokemon = { _evolutions = EVOLUTIONS }
function Pokemon.evolutions(species) return EVOLUTIONS[species] or {} end
function Pokemon.learnset(species) return LISTS[species] or {} end
function Pokemon.speciesOf(mon) return mon.species end
local MoveLearn = {}
function MoveLearn.relearnableMoves(mon)
  local out = {}
  for _, row in ipairs(mon and LISTS[mon.species] or {}) do
    if row[1] <= mon.level then out[#out + 1] = row[2] end
  end
  return out
end
local waits = StoneMoves.install({ Pokemon = Pokemon, MoveLearn = MoveLearn, Patch = Patch,
  powerOf = function(move) return move end }, LineMoves.reader(Pokemon))

check(waits(2, 90) == 40 and waits(2, 80) == 35, "by its power")
check(waits(2, 91) == 29, "or from the pre-evolution's level, if sooner")
check(waits(2, 60) == nil, "not a weak move")
check(waits(2, 85) == nil and waits(2, 95) == nil, "nor one a level teaches it")
check(waits(5, 85) == 31, "the earliest of the whole line")
check(waits(5, 120) == 40 and waits(5, 100) == nil, "below the level it can exist at, and from it on")
check(waits(4, 80) == nil and waits(6, 90) == nil and waits(1, 90) == nil, "only who evolves with a stone")
check(waits(2, 100) == nil, "a move not in its list")

local function offers(species, level)
  return table.concat(MoveLearn.relearnableMoves({ species = species, level = level }), " ")
end
check(offers(2, 25) == "60", "at 25: " .. offers(2, 25))
check(offers(2, 29) == "91 60 85", "at 29: " .. offers(2, 29))
check(offers(2, 35) == "80 91 60 85 95", "at 35: " .. offers(2, 35))
check(offers(2, 40) == "80 91 60 90 85 95", "at 40, all in their order: " .. offers(2, 40))
check(offers(6, 10) == "90", "another way to evolve, as before")
check(#MoveLearn.relearnableMoves(nil) == 0, "no Pokemon, nothing to remember")

t.finish()
