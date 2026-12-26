-- The line's moves (src/LineMoves.lua): the rule, who comes before whom,
-- and what the two wrapped functions answer over a stand-in engine.  The
-- real game is the driver's job (tests/drivers/line_moves.lua).
package.path = "./?.lua;" .. package.path
local LineMoves = require("adv_movesets.src.LineMoves")
local Patch = require("adv_movesets.src.shared.Patch")
local Kit = require("shared.tests.kit")
local t = Kit.new()
local check = t.check

local function text(rows)
  local out = {}
  for i, row in ipairs(rows) do out[i] = type(row) == "table" and row[1] .. ":" .. row[2] or tostring(row) end
  return table.concat(out, " ")
end

-- The rule.
local own = { { 1, 10 }, { 20, 11 } }
local taken = LineMoves.taken(own, { { { 1, 12 }, { 5, 10 }, { 20, 13 }, { 30, 12 } }, { { 7, 13 }, { 9, 14 } } })
check(text(taken) == "1:12 20:13 9:14", "each move once, from the nearest that has it: " .. text(taken))
check(text(LineMoves.merge(own, taken)) == "1:10 1:12 9:14 20:11 20:13", "by level, the species' own first")
check(text(LineMoves.taken({ { level = 1, move = 10 } }, { { { level = 4, move = 11 } } })) == "4:11",
  "rows with names")
check(text(own) == "1:10 20:11", "the species' list is not touched")

-- Who comes before whom: 1 -> 2 -> 3 and 4; 5 -> 5 (a hack's loop).
local EVOLUTIONS = { [1] = { { target = 2 } }, [2] = { { target = 3 }, { target = 4 } },
  [5] = { { target = 5 } } }
local parents = LineMoves.parents(EVOLUTIONS)
check(table.concat(LineMoves.ancestors(parents, 3), " ") == "2 1", "the nearest first")
check(#LineMoves.ancestors(parents, 1) == 0 and #LineMoves.ancestors(parents, 5) == 0, "a first stage has none")
check(#LineMoves.ancestors({ [6] = { 7 }, [7] = { 6 } }, 6) == 1, "a loop ends")

-- The engine's functions.
local LISTS = {
  [1] = { { 1, 100 }, { 8, 101 }, { 22, 102 } },
  [2] = { { 1, 100 }, { 22, 103 } },
  [3] = { { 1, 104 }, { 22, 105 } },
}
local Pokemon = { _evolutions = EVOLUTIONS }
function Pokemon.evolutions(species) return Pokemon._evolutions[species] or {} end
function Pokemon.learnset(species) return LISTS[species] or {} end
function Pokemon.speciesOf(mon) return mon.species end
function Pokemon.speciesFromName(name) return name == "THREE" and 3 or nil end
function Pokemon.knowsMove(mon, move) return mon.moves[move] == true end
function Pokemon.movesLearnedAt(species, level)
  local out = {}
  for _, row in ipairs(Pokemon.learnset(species)) do
    if row[1] == level then out[#out + 1] = row[2] end
  end
  return out
end
local MoveLearn = {}
function MoveLearn.relearnableMoves(mon)
  local out = {}
  for _, row in ipairs(mon and LISTS[mon.species] or {}) do
    if row[1] <= mon.level and not mon.moves[row[2]] then out[#out + 1] = row[2] end
  end
  return out
end
local reader = LineMoves.reader(Pokemon)
LineMoves.install({ Pokemon = Pokemon, MoveLearn = MoveLearn, Patch = Patch }, reader)
check(text(reader.rows(3)) == "1:104 1:100 8:101 22:105 22:103 22:102", "the full list: " .. text(reader.rows(3)))
check(text(reader.rows("THREE")) == text(reader.rows(3)) and #reader.rows("NOBODY") == 0, "by name too")
check(text(Pokemon.movesLearnedAt(3, 22)) == "105 103 102", "a level's own move, then the line's")
check(text(Pokemon.movesLearnedAt(1, 8)) == "101", "a first stage as before")
check(#Pokemon.learnset(3) == 2, "the engine's list stays the species' own")
local mon = { species = 3, level = 21, moves = { [100] = true } }
check(text(MoveLearn.relearnableMoves(mon)) == "104 101", "remembers up to its level what it does not know")
check(#MoveLearn.relearnableMoves(nil) == 0, "no Pokemon, nothing to remember")

-- The game's data read again: a new table of evolutions.
Pokemon._evolutions = {}
check(text(reader.rows(3)) == "1:104 22:105", "the line is read from the table in use")

t.finish()
