-- What MOVESETS ADVANCE gives the player's Pokemon apart from the lists,
-- which wild Pokemon and trainers are built from too (MovesetData.lua):
--
--   evolution: the moves the later games teach on evolving.  The engine only
--              offers an evolved Pokemon the rows of the level it has, so
--              they are added to that offer, first, whatever the level and
--              the way: a level, a stone, a trade.
--   late:      the rows of a list no Pokemon of the line can reach, again
--              after the evolution's level.  src/LineMoves.lua reads them.
--
-- Nothing is kept in the save.
local PlayerMoves = {}

-- `player`: from Movesets.apply, nil with MOVESETS on ORIGINAL;
-- numberOf(name): a move's number.  evolution(species) -> { number, ... },
-- late(species) -> { { level, number }, ... }.
function PlayerMoves.reader(player, numberOf)
  player = player or { evolution = {}, late = {} }
  local reader = {}

  function reader.evolution(species)
    local out = {}
    for _, name in ipairs(player.evolution[tonumber(species)] or {}) do out[#out + 1] = numberOf(name) end
    return out
  end

  function reader.late(species)
    local out = {}
    for _, row in ipairs(player.late[tonumber(species)] or {}) do
      out[#out + 1] = { row[1], numberOf(row[2]) }
    end
    return out
  end

  return reader
end

-- The offer of a Pokemon just evolved: `moves` it does not know, then the
-- rest of `offered`, each once.  Rows are the engine's { level, moveId }.
function PlayerMoves.offer(moves, offered, level, knows)
  local out, seen = {}, {}
  for _, move in ipairs(moves) do
    if not seen[move] and not knows(move) then
      seen[move] = true
      out[#out + 1] = { level = level, moveId = move }
    end
  end
  for _, row in ipairs(offered) do
    if not seen[row.moveId] then out[#out + 1] = row end
  end
  return out
end

-- `env`: Evolution (src.core.game3.evolution), LearnMove
-- (src.core.game3.battle.learn_move), Pokemon, Patch.
function PlayerMoves.install(env, reader)
  -- The Pokemon that evolved and were not asked yet.
  local evolved = setmetatable({}, { __mode = "k" })
  env.Patch.wrap(env.Evolution, "apply", "adv_movesets.evolution", function(original, mon, ...)
    if type(mon) == "table" then evolved[mon] = true end
    return original(mon, ...)
  end)
  env.Patch.wrap(env.LearnMove, "movesForLevels", "adv_movesets.evolution", function(original, mon, levels)
    local offered = original(mon, levels)
    if not mon or not evolved[mon] then return offered end
    evolved[mon] = nil
    return PlayerMoves.offer(reader.evolution(env.Pokemon.speciesOf(mon)), offered, tonumber(mon.level) or 1,
      function(move) return env.Pokemon.knowsMove(mon, move) end)
  end)
end

return PlayerMoves
