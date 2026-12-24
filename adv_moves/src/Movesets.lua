-- MOVESETS ADVANCE (plan stage 2, PR 8): what each species learns, from
-- the latest games, among the moves the Gen 3 games have.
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

-- Writes the data into `content` (mod.content).  Returns the species and
-- moves this game lacks (another mod or a hack), which are left alone, and
-- the tutor moves each species gains, by the species' engine number.
function Movesets.apply(content, data)
  local missing, tutors = {}, {}
  local function known(move)
    if content.moves:get(move) ~= nil then return true end
    missing[#missing + 1] = move
    return false
  end
  local function only_known(list)
    local out = {}
    for _, move in ipairs(list or {}) do
      if known(move) then out[#out + 1] = move end
    end
    return out
  end
  local names = {}
  for name in pairs(data.levels) do names[#names + 1] = name end
  table.sort(names)
  for _, name in ipairs(names) do
    local current = content.pokemon:get(name)
    if current == nil then
      missing[#missing + 1] = name
    else
      local list = {}
      for _, row in ipairs(data.levels[name]) do
        if known(row[2]) then list[#list + 1] = row end
      end
      local first, rest = Movesets.split(list)
      local patch = { level1Moves = first, learnset = rest }
      if data.tm[name] then
        patch.tmhm = Movesets.union(current.tmhm, only_known(data.tm[name]))
      end
      if data.egg[name] then
        patch.eggMoves = Movesets.union(current.eggMoves, only_known(data.egg[name]))
      end
      content.pokemon:patch(name, patch)
      if data.tutor[name] and current.index then
        local set = {}
        for _, move in ipairs(only_known(data.tutor[name])) do set[move] = true end
        tutors[current.index] = set
      end
    end
  end
  return missing, tutors
end

-- The tutor check: what the ROM allows, plus the species' new tutor moves.
-- `env`: MoveLearn (src.core.game3.move_learn), Patch, tutors (from
-- apply), moveName(moveNumber) -> registry id.
function Movesets.install(env)
  env.Patch.wrap(env.MoveLearn, "canLearnTutorMove", "adv_moves.tutor",
    function(original, species, tutor)
      if original(species, tutor) then return true end
      local set = env.tutors[tonumber(species)]
      if not set then return false end
      local move = env.MoveLearn.tutorMove(tutor)
      local name = move and env.moveName(move)
      return name ~= nil and set[name] == true
    end)
end

return Movesets
