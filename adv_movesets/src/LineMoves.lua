-- The line's moves (gpicart's pick, 2026-12-26): an evolved Pokemon can
-- still learn the level-up moves of its pre-evolutions, with either
-- MOVESETS, so a stone used early costs no move.
--
-- A species' full list is its own rows plus, from each pre-evolution, the
-- moves it has no row of its own for, at the level the nearest one that
-- learns them does (Ninetales gets Vulpix's Will-O-Wisp at 22).
--
-- A row of its own below the level the species can exist at, or at level 1,
-- is never reached by levels.  Then the first pre-evolution that learns the
-- move later gives its level too (Raichu gets Thunderbolt when Pikachu
-- does); a move no pre-evolution learns comes from MovesetData's `late`
-- rows (Kadabra's Psybeam).
--
-- With MOVESETS on ADVANCE a species' own list has one move a level
-- (tools/learnsets.py), and a row from the line never lands on a taken
-- one: LineMoves.apart.  ORIGINAL keeps the levels as they come.
--
-- The full list is never the engine's own: Pokemon.learnset is what wild
-- Pokemon and trainers without written moves are built from, their last
-- four rows, and the line's rows would push their own moves out.  Only
-- what the player's Pokemon learn reads it, through install(): a level
-- gained in battle, by a Rare Candy or at the Day Care and an evolution
-- (Pokemon.movesLearnedAt), and the move relearner.  The Pokedex pages ask
-- for it: exports.lineMoves(species).
--
-- Nothing is kept in the save.
local LineMoves = {}

local function levelOf(row) return tonumber(row[1] or row.level) or 0 end
local function moveOf(row) return tonumber(row[2] or row.move) or 0 end

-- The rows a species takes from its line: `own` is its list, `lists` its
-- pre-evolutions', nearest first; `floor`, the lowest level it can exist at
-- (1 without it).  A move is taken from the nearest that has it, and when
-- that row or its own is not reached by levels, from the nearest that has
-- it above the floor too.  Rows are { level, move number }.
function LineMoves.taken(own, lists, floor)
  floor = floor or 1
  local have, reached, out = {}, {}, {}
  for _, row in ipairs(own) do
    local level, move = levelOf(row), moveOf(row)
    have[move] = true
    reached[move] = reached[move] or (level > 1 and level >= floor)
  end
  for _, list in ipairs(lists) do
    for _, row in ipairs(list) do
      local level, move = levelOf(row), moveOf(row)
      local later = level > floor and not reached[move]
      if move > 0 and (later or not have[move]) then
        have[move], reached[move] = true, level > floor
        out[#out + 1] = { level, move }
      end
    end
  end
  return out
end

-- Nothing is learned after this level (tools/learnsets.py).
local LAST_LEVEL = 65

-- The free level nearest to `level`: after it, else before it but above
-- `floor`, else itself.
local function freeLevel(used, level, floor)
  for at = level, LAST_LEVEL do if not used[at] then return at end end
  for at = level - 1, floor + 1, -1 do if not used[at] then return at end end
  return level
end

-- `taken` with each row on a level of its own, neither the species' nor
-- another row's.  Rows at level 1 or below `floor`, which no level teaches,
-- stay.
function LineMoves.apart(own, taken, floor)
  floor = floor or 1
  local used, out = {}, {}
  for _, row in ipairs(own) do used[levelOf(row)] = true end
  for i, row in ipairs(LineMoves.merge({}, taken)) do
    local level = row[1]
    if level > 1 and level >= floor then level = freeLevel(used, level, floor) end
    used[level] = true
    out[i] = { level, row[2] }
  end
  return out
end

-- `own` and `taken` in one list by level; on a tie the species' own first,
-- then in the order they came.
function LineMoves.merge(own, taken)
  local keyed = {}
  for _, list in ipairs({ own, taken }) do
    for _, row in ipairs(list) do
      keyed[#keyed + 1] = { levelOf(row), moveOf(row), at = #keyed }
    end
  end
  table.sort(keyed, function(a, b)
    if a[1] ~= b[1] then return a[1] < b[1] end
    return a.at < b.at
  end)
  local out = {}
  for i, row in ipairs(keyed) do out[i] = { row[1], row[2] } end
  return out
end

-- { species = the ones that evolve into it }, from the engine's table of
-- evolutions, in the species' order.
function LineMoves.parents(evolutions)
  local species, parents = {}, {}
  for id in pairs(evolutions) do
    if type(id) == "number" then species[#species + 1] = id end
  end
  table.sort(species)
  for _, id in ipairs(species) do
    for _, evo in ipairs(evolutions[id]) do
      local into = tonumber(evo.target or evo.species or evo.into)
      if into and into ~= id then
        parents[into] = parents[into] or {}
        table.insert(parents[into], id)
      end
    end
  end
  return parents
end

-- The pre-evolutions of a species, nearest first.
function LineMoves.ancestors(parents, species)
  local out, seen, queue, at = {}, { [species] = true }, { species }, 1
  while queue[at] do
    for _, id in ipairs(parents[queue[at]] or {}) do
      if not seen[id] then
        seen[id] = true
        out[#out + 1], queue[#queue + 1] = id, id
      end
    end
    at = at + 1
  end
  return out
end

-- The ways to evolve whose number is a level (src/core/game3/evolution.lua).
local BY_LEVEL = { [4] = true, [8] = true, [9] = true, [10] = true, [11] = true, [12] = true,
  [13] = true, [14] = true }

-- A stone, a trade or friendship has no level: nobody evolves by one before
-- this, so Raichu's Thunderbolt, at 6 in its list, counts as not reached.
local BY_OTHER = 10

-- The lowest level a species can exist at by evolving: its evolution's or
-- BY_OTHER, and never below the pre-evolution's own.
function LineMoves.floor(evolutions, parents, species, seen)
  seen = seen or {}
  if seen[species] then return 1 end
  seen[species] = true
  local lowest
  for _, id in ipairs(parents[species] or {}) do
    local before = LineMoves.floor(evolutions, parents, id, seen)
    for _, evo in ipairs(evolutions[id]) do
      if tonumber(evo.target or evo.species or evo.into) == species then
        local level = BY_LEVEL[tonumber(evo.method)] and tonumber(evo.param) or BY_OTHER
        lowest = math.min(lowest or math.huge, math.max(before, level))
      end
    end
  end
  seen[species] = nil
  return lowest or 1
end

-- A species' number, from it, its name or a Pokemon.
local function numberOf(Pokemon, species)
  if type(species) == "table" then species = Pokemon.speciesOf(species) end
  if type(species) == "string" then species = Pokemon.speciesFromName(species) end
  return tonumber(species)
end

-- LineMoves.taken, on levels of their own with `apart`.
local function takenBy(own, lists, floor, apart)
  local taken = LineMoves.taken(own, lists, floor)
  return apart and LineMoves.apart(own, taken, floor) or taken
end

-- What a species takes moves from: its late rows, then the list and the late
-- rows of each of `ancestors`.
local function lineLists(Pokemon, late, species, ancestors)
  local out = { late(species) }
  for _, id in ipairs(ancestors) do
    out[#out + 1] = Pokemon.learnset(id)
    out[#out + 1] = late(id)
  end
  return out
end

-- A reader of the engine's lists as they are now (`Pokemon`:
-- src.core.game3.pokemon): taken(species), rows(species), ancestors(species)
-- and floor(species).  late(species): the rows only the player's Pokemon read
-- (src/PlayerMoves.lua), if any.  apart: one move a level.
function LineMoves.reader(Pokemon, late, apart)
  late = late or function() return {} end
  local reader = {}
  -- The engine's table of evolutions -> parents: a new table when the
  -- game's data is read again.
  local byTable = setmetatable({}, { __mode = "k" })

  local function parents()
    Pokemon.evolutions(1)  -- reads the game's data the first time
    local evolutions = Pokemon._evolutions or {}
    byTable[evolutions] = byTable[evolutions] or LineMoves.parents(evolutions)
    return byTable[evolutions]
  end

  function reader.ancestors(species) return LineMoves.ancestors(parents(), species) end

  function reader.floor(species)
    local before = parents()
    return LineMoves.floor(Pokemon._evolutions or {}, before, species)
  end

  function reader.taken(species)
    species = numberOf(Pokemon, species)
    if not species then return {} end
    return takenBy(Pokemon.learnset(species), lineLists(Pokemon, late, species, reader.ancestors(species)),
      reader.floor(species), apart)
  end

  -- The full list, by level.
  function reader.rows(species)
    species = numberOf(Pokemon, species)
    return LineMoves.merge(species and Pokemon.learnset(species) or {}, reader.taken(species))
  end

  return reader
end

-- What the relearner offers `mon`: `offered`, the game's answer, and the
-- line's moves up to its level that it does not know, by level.
function LineMoves.relearnable(env, reader, mon, offered)
  local offer, out = {}, {}
  for _, move in ipairs(offered) do offer[move] = true end
  for _, row in ipairs(reader.taken(mon)) do
    if row[1] <= (tonumber(mon.level) or 0) and not env.Pokemon.knowsMove(mon, row[2]) then
      offer[row[2]] = true
    end
  end
  for _, row in ipairs(reader.rows(mon)) do
    if offer[row[2]] then
      offer[row[2]] = nil
      out[#out + 1] = row[2]
    end
  end
  for _, move in ipairs(offered) do
    if offer[move] then out[#out + 1] = move end
  end
  return out
end

-- `env`: Pokemon, MoveLearn (src.core.game3.move_learn), Patch.
function LineMoves.install(env, reader)
  env.Patch.wrap(env.Pokemon, "movesLearnedAt", "adv_movesets.line", function(original, species, level)
    local out = original(species, level)
    for _, row in ipairs(reader.taken(species)) do
      if row[1] == tonumber(level) then out[#out + 1] = row[2] end
    end
    return out
  end)
  env.Patch.wrap(env.MoveLearn, "relearnableMoves", "adv_movesets.line", function(original, mon)
    local offered = original(mon)
    if not mon then return offered end
    return LineMoves.relearnable(env, reader, mon, offered)
  end)
end

return LineMoves
