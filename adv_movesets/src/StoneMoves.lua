-- The strong moves the relearner keeps for later (gpicart's pick,
-- 2026-12-28).  The later games' lists give a Pokemon that evolves with a
-- stone its strong moves at level 1 or close to it, below any level it can
-- evolve at: with a Fire Stone used early, an Arcanine of level 25 could
-- remember Flamethrower, which Growlithe learns at 65.
--
-- Such a move is remembered from level 35 with 80 of power or more, and
-- from 40 with 90 or more; or from the level a pre-evolution learns it, if
-- that comes first, so the stone never costs a move (Ninetales remembers
-- Flamethrower at 29, as Vulpix learns it).
--
-- Only what the relearners offer the player: RELEARN and the games' own.
-- The lists, the moves a Pokemon knows, the ones it learns by level or on
-- evolving, wild Pokemon and trainers stay as they were.  With MOVESETS on
-- ADVANCE only: the ROM's lists have their own order.
local StoneMoves = {}

-- The way to evolve by using an item (src/core/game3/evolution.lua).
local BY_STONE = 7

-- The least power of each group and its level, the strongest first.
StoneMoves.LEVELS = { { power = 90, level = 40 }, { power = 80, level = 35 } }

-- The level a move of `power` waits for, nil when it is not a strong one.
function StoneMoves.levelOf(power)
  for _, group in ipairs(StoneMoves.LEVELS) do
    if (tonumber(power) or 0) >= group.power then return group.level end
  end
end

-- The lowest level `rows` ({ level, move }) give a move at, nil without it.
local function lowest(rows, move)
  local out
  for _, row in ipairs(rows) do
    if tonumber(row[2] or row.move) == move then
      out = math.min(out or math.huge, tonumber(row[1] or row.level) or 0)
    end
  end
  return out
end

-- waits(species, move): the level the species remembers the move from, nil
-- when nothing holds it back.  `env`: Pokemon, powerOf(move); `line`:
-- LineMoves.reader's.
function StoneMoves.reader(env, line)
  local Pokemon = env.Pokemon

  local function byStone(species, before)
    for _, id in ipairs(before) do
      for _, evo in ipairs(Pokemon.evolutions(id)) do
        if tonumber(evo.method) == BY_STONE and tonumber(evo.target) == species then return true end
      end
    end
    return false
  end

  return function(species, move)
    local level = StoneMoves.levelOf(env.powerOf(move))
    local own = level and lowest(Pokemon.learnset(species), move)
    if not own then return nil end
    local before = line.ancestors(species)
    if not byStone(species, before) then return nil end
    -- A level teaches it: it is remembered from there on, as always.
    if own > 1 and own >= line.floor(species) then return nil end
    for _, id in ipairs(before) do
      level = math.min(level, lowest(Pokemon.learnset(id), move) or level)
    end
    return level
  end
end

-- `env`: Pokemon, MoveLearn (src.core.game3.move_learn), powerOf(move), Patch.
-- After LineMoves.install, whose answer this one shortens.
function StoneMoves.install(env, line)
  local waits = StoneMoves.reader(env, line)
  env.Patch.wrap(env.MoveLearn, "relearnableMoves", "adv_movesets.stone", function(original, mon)
    local offered = original(mon)
    if not mon then return offered end
    local species, level, out = tonumber(env.Pokemon.speciesOf(mon)), tonumber(mon.level) or 0, {}
    for _, move in ipairs(offered) do
      if level >= (waits(species, move) or 0) then out[#out + 1] = move end
    end
    return out
  end)
  return waits
end

return StoneMoves
