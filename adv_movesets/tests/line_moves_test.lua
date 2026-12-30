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
check(text(taken) == "1:12 5:10 20:13 30:12 9:14", "from the nearest that has it: " .. text(taken))
check(text(LineMoves.merge(own, taken)) == "1:10 1:12 5:10 9:14 20:11 20:13 30:12",
  "by level, the species' own first")
-- A species that exists from level 16 on: its own rows below are not reached.
local evolved = { { 1, 10 }, { 12, 11 }, { 16, 12 }, { 30, 13 } }
taken = LineMoves.taken(evolved, { { { 6, 10 }, { 19, 11 }, { 25, 11 }, { 20, 12 }, { 40, 13 }, { 9, 14 } } }, 16)
check(text(taken) == "19:11 9:14", "a row below the floor comes again with the pre-evolution's: " .. text(taken))
check(text(LineMoves.taken({ { level = 1, move = 10 } }, { { { level = 4, move = 11 } } })) == "4:11",
  "rows with names")
check(text(own) == "1:10 20:11", "the species' list is not touched")

-- Who comes before whom: 1 -> 2 -> 3 and 4; 5 -> 5 (a hack's loop).
local EVOLUTIONS = { [1] = { { target = 2 } }, [2] = { { target = 3 }, { target = 4 } },
  [5] = { { target = 5 } } }
local parents = LineMoves.parents(EVOLUTIONS)
check(table.concat(LineMoves.ancestors(parents, 3), " ") == "2 1", "the nearest first")
check(#LineMoves.ancestors(parents, 1) == 0 and #LineMoves.ancestors(parents, 5) == 0, "a first stage has none")
local LEVELS = { [1] = { { method = 4, param = 16, target = 2 } },
  [2] = { { method = 5, param = 0, target = 3 }, { method = 7, param = 90, target = 4 } },
  [6] = { { method = 5, param = 0, target = 7 }, { method = 4, param = 37, target = 7 } },
  [5] = { { method = 4, param = 9, target = 5 } } }
local before = LineMoves.parents(LEVELS)
local function floorOf(species) return LineMoves.floor(LEVELS, before, species) end
check(floorOf(1) == 1 and floorOf(2) == 16, "from the evolution's level")
check(floorOf(3) == 16 and floorOf(4) == 16, "a trade or a stone: the pre-evolution's")
check(floorOf(7) == 10 and floorOf(5) == 1, "the earliest of two ways, 10 without a level; a loop ends")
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

-- The rows only the player's Pokemon read, the pre-evolutions' too.
local late = LineMoves.reader(Pokemon, function(species) return species == 2 and { { 21, 106 } } or {} end)
check(text(late.taken(2)) == "21:106 8:101 22:102", "a late row: " .. text(late.taken(2)))
check(text(late.taken(3)):find("21:106", 1, true) ~= nil, "and for what it evolves into")

-- One move a level (MOVESETS on ADVANCE).
local function apart(...) return text(LineMoves.apart(...)) end
check(apart({ { 22, 1 }, { 23, 2 } }, { { 22, 3 }, { 22, 4 }, { 8, 5 } }) == "8:5 24:3 25:4", "to the next free level")
check(apart({ { 64, 1 }, { 65, 2 } }, { { 65, 3 }, { 64, 4 } }) == "63:4 62:3", "before it, with no room up to 65")
check(apart({ { 1, 1 }, { 9, 2 } }, { { 1, 3 }, { 9, 4 } }, 16) == "1:3 9:4", "rows no level teaches stay")
local spaced = LineMoves.reader(Pokemon, nil, true)
check(text(spaced.rows(3)) == "1:104 1:100 8:101 22:105 23:103 24:102", "the full list: " .. text(spaced.rows(3)))

-- The game's data read again: a new table of evolutions.
Pokemon._evolutions = {}
check(text(reader.rows(3)) == "1:104 22:105", "the line is read from the table in use")

t.finish()
