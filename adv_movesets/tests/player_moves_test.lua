-- What only the player's Pokemon read (src/PlayerMoves.lua): the readers and
-- the offer after an evolution, over a stand-in engine.  The real game is
-- the driver's job (tests/drivers/evolution_moves.lua).
package.path = "./?.lua;" .. package.path
local PlayerMoves = require("adv_movesets.src.PlayerMoves")
local Patch = require("adv_movesets.src.shared.Patch")
local t = require("shared.tests.kit").new()
local check = t.check

local NUMBERS = { CONFUSION = 93, PSYBEAM = 60, TACKLE = 33 }
local reader = PlayerMoves.reader({
  evolution = { [64] = { "CONFUSION", "TACKLE" } },
  late = { [64] = { { 21, "PSYBEAM" } } },
}, function(name) return NUMBERS[name] end)
check(table.concat(reader.evolution(64), " ") == "93 33", "moves on evolving, by number")
check(reader.late(64)[1][1] == 21 and reader.late(64)[1][2] == 60, "late rows, by number")
check(#reader.evolution(1) == 0 and #reader.late(1) == 0, "a species without any")
local none = PlayerMoves.reader(nil, function() end)
check(#none.evolution(64) == 0 and #none.late(64) == 0, "MOVESETS on ORIGINAL: none")

local function text(rows)
  local out = {}
  for i, row in ipairs(rows) do out[i] = row.level .. ":" .. row.moveId end
  return table.concat(out, " ")
end

-- The engine: a level's rows are move 60 at 16, move 93 at 30.
local Pokemon = {
  speciesOf = function(mon) return mon.species end,
  knowsMove = function(mon, move) return mon.moves[move] == true end,
}
local LearnMove = {
  movesForLevels = function(_, levels)
    local move = ({ [16] = 60, [30] = 93 })[levels[1]]
    return move and { { level = levels[1], moveId = move } } or {}
  end,
}
local Evolution = { apply = function(mon, species) mon.species = species; return true, "more" end }
PlayerMoves.install({ Evolution = Evolution, LearnMove = LearnMove, Pokemon = Pokemon, Patch = Patch }, reader)

local mon = { species = 63, level = 16, moves = { [33] = true } }
check(text(LearnMove.movesForLevels(mon, { 16 })) == "16:60", "a level alone offers its rows")
local ok, more = Evolution.apply(mon, 64)
check(ok == true and more == "more", "the engine's answer goes through")
check(text(LearnMove.movesForLevels(mon, { 16 })) == "16:93 16:60", "evolved: its move first, not one it knows")
check(text(LearnMove.movesForLevels(mon, { 16 })) == "16:60", "asked once")
local late = { species = 63, level = 30, moves = {} }
Evolution.apply(late, 64)
check(text(LearnMove.movesForLevels(late, { 30 })) == "30:93 30:33", "evolved late: offered too, and once")
check(#LearnMove.movesForLevels(nil, { 1 }) == 0, "no Pokemon")

t.finish()
