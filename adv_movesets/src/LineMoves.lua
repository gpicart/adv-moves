-- The line's moves (gpicart's pick, 2026-12-26): an evolved Pokemon can
-- still learn the level-up moves of its pre-evolutions, with either
-- MOVESETS, so a stone used early costs no move.
--
-- A species' full list is its own rows plus, from each pre-evolution, the
-- moves it has no row of its own for, at the level the nearest one that
-- learns them does (Ninetales gets Vulpix's Will-O-Wisp at 22).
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
-- pre-evolutions', nearest first.  A move is taken once, from the nearest
-- that has it.  Rows are { level, move number }.
function LineMoves.taken(own, lists)
  local have, out = {}, {}
  for _, row in ipairs(own) do have[moveOf(row)] = true end
  for _, list in ipairs(lists) do
    for _, row in ipairs(list) do
      local move = moveOf(row)
      if move > 0 and not have[move] then
        have[move] = true
        out[#out + 1] = { levelOf(row), move }
      end
    end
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

-- A reader of the engine's lists as they are now (`Pokemon`:
-- src.core.game3.pokemon): taken(species) and rows(species).
function LineMoves.reader(Pokemon)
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

  local function numberOf(species)
    if type(species) == "table" then species = Pokemon.speciesOf(species) end
    if type(species) == "string" then species = Pokemon.speciesFromName(species) end
    return tonumber(species)
  end

  function reader.taken(species)
    species = numberOf(species)
    if not species then return {} end
    local lists = {}
    for i, id in ipairs(LineMoves.ancestors(parents(), species)) do lists[i] = Pokemon.learnset(id) end
    return LineMoves.taken(Pokemon.learnset(species), lists)
  end

  -- The full list, by level.
  function reader.rows(species)
    species = numberOf(species)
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
