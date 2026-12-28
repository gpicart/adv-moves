-- MOVESETS ADVANCE (plan stage 2, PR 8): what each species learns, from
-- the latest games, among the moves the Gen 3 games have and the new ones
-- of NEW MOVES.
--
-- The data is generated (src/MovesetData.lua, by tools/learnsets.py):
--   levels: the whole level-up list of a species, {{level, MOVE}, ...},
--           level 1 moves first; it replaces the ROM's list.
--   tm, tutor, egg: moves a species gains by TM/HM, tutor and egg; added
--           to what the ROM gives, never taken away.
--
-- Level-up lists, TM/HM lists and egg moves are fields of the `pokemon`
-- registry, so the engine's own functions (Pokemon.learnset,
-- movesAtLevel, the TM check, eggMoves) answer with the new lists
-- everywhere: level-up, evolution, the relearner, breeding, wild Pokemon
-- and trainers without written moves.  Tutors are not in the registry:
-- install() wraps the engine's tutor check.
local Movesets = {}

-- The moves `levels` gives a species, as the registry takes them.
function Movesets.split(list)
  local first, rest = {}, {}
  for _, row in ipairs(list) do
    local level, move = row[1], row[2]
    if level <= 1 then first[#first + 1] = move
    else rest[#rest + 1] = { level = level, move = move } end
  end
  return first, rest
end

-- `base` plus the moves of `adds` it lacks, in order.
function Movesets.union(base, adds)
  local out, seen = {}, {}
  for _, move in ipairs(base or {}) do
    if not seen[move] then seen[move] = true; out[#out + 1] = move end
  end
  for _, move in ipairs(adds or {}) do
    if not seen[move] then seen[move] = true; out[#out + 1] = move end
  end
  return out
end

-- filter(list, key): the rows of `list` whose move (row[key], or the row
-- itself without a key) the game has; the others go to `missing`.  A move
-- hidden(move) says true for is left out without a word: a new move not
-- made yet, or all of them with NEW MOVES off.
local function newFilter(content, missing, hidden)
  return function(list, key)
    local out = {}
    for _, row in ipairs(list or {}) do
      local move = key and row[key] or row
      if hidden(move) then goto continue end
      if content.moves:get(move) ~= nil then out[#out + 1] = row
      else missing[#missing + 1] = move end
      ::continue::
    end
    return out
  end
end

-- The registry patch of one species: `current` is its record today.
local function speciesPatch(current, name, data, filter)
  local first, rest = Movesets.split(filter(data.levels[name], 2))
  local patch = { level1Moves = first, learnset = rest }
  if data.tm[name] then
    patch.tmhm = Movesets.union(current.tmhm, filter(data.tm[name]))
  end
  if data.egg[name] then
    patch.eggMoves = Movesets.union(current.eggMoves, filter(data.egg[name]))
  end
  return patch
end

local function setOf(list)
  local set = {}
  for _, move in ipairs(list) do set[move] = true end
  return set
end

-- Writes the data into `content` (mod.content).  Returns the species and
-- moves this game lacks (another mod or a hack), which are left alone; the
-- tutor moves each species gains, by the species' engine number; and what
-- only the player's Pokemon read (src/PlayerMoves.lua), by that number too:
-- evolution = { move names }, late = { { level, move name } }.
-- hidden(move): the new moves to leave out (none without it).
function Movesets.apply(content, data, hidden)
  local missing, tutors, names = {}, {}, {}
  local player = { evolution = {}, late = {} }
  local filter = newFilter(content, missing, hidden or function() return false end)
  for name in pairs(data.levels) do names[#names + 1] = name end
  table.sort(names)
  for _, name in ipairs(names) do
    local current = content.pokemon:get(name)
    if current == nil then
      missing[#missing + 1] = name
    else
      content.pokemon:patch(name, speciesPatch(current, name, data, filter))
      if data.tutor[name] and current.index then
        tutors[current.index] = setOf(filter(data.tutor[name]))
      end
      if current.index then
        player.evolution[current.index] = filter((data.evolution or {})[name])
        player.late[current.index] = filter((data.late or {})[name], 2)
      end
    end
  end
  return missing, tutors, player
end

-- The tutor check: what the ROM allows, plus the species' new tutor moves.
-- `env`: MoveLearn (src.core.game3.move_learn), Patch, tutors (from
-- apply), moveName(moveNumber) -> registry id.
function Movesets.install(env)
  env.Patch.wrap(env.MoveLearn, "canLearnTutorMove", "adv_movesets.tutor",
    function(original, species, tutor)
      if original(species, tutor) then return true end
      local set = env.tutors[tonumber(species)]
      if not set then return false end
      local move = env.MoveLearn.tutorMove(tutor)
      local name = move and env.moveName(move)
      return name ~= nil and set[name] == true
    end)
  Movesets.letForget(env)
end

-- The lists have moves of HMs (Mudkip's Rock Smash at 8), long before the HM
-- and with no Move Deleter near: they can be replaced like any other.
-- `Pokemon.isHmMove` is what keeps them, in every screen and in battle.
function Movesets.letForget(env)
  env.Patch.wrap(env.Pokemon, "isHmMove", "adv_movesets.forget", function() return false end)
end

return Movesets
