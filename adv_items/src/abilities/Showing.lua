-- An ability of the later games where the engine reads a Pokemon's own field: battle,
-- the summaries, and what an ability does on the map.
local Showing = {}

local TAG = "adv_items.abilities"

-- Puts back the fields and hands on what the call answered.
local function finish(saved, ok, ...)
  for mon, was in pairs(saved) do mon.ability, mon.abilityId, mon.abilityNum = was[1], was[2], was[3] end
  if not ok then error((...), 0) end
  return ...
end

-- Runs fn(...) with the later ability of these Pokemon in the game's own
-- field, and the ordinary one back in it afterwards, whatever happens.
function Showing.during(slot, mons, fn, ...)
  local saved
  for _, mon in pairs(mons) do
    local later = type(mon) == "table" and slot:later(mon)
    if later then
      saved = saved or {}
      saved[mon] = { mon.ability, mon.abilityId, mon.abilityNum }
      mon.ability, mon.abilityId, mon.abilityNum = later, later, nil
    end
  end
  if not saved then return fn(...) end
  return finish(saved, pcall(fn, ...))
end

-- The battler, not its Pokemon: a battle copies the Pokemon's field back to
-- the party when it ends.
local function installBattle(env)
  env.Patch.wrap(env.State, "makeBattler", TAG, function(original, mon, ...)
    local battler = original(mon, ...)
    local later = battler and battler.mon and env.slot:later(battler.mon)
    if later then battler.ability = later end
    return battler
  end)
end

-- The three summaries, for the one Pokemon each shows.  Emerald's only draws
-- what FireRed's keeps; Ruby's shows a copy of one that is in a box.
local function installSummaries(env)
  for draws, menu in pairs({ [env.Summary] = env.Summary, [env.EmeraldSummary] = env.Summary,
    [env.RubySummary] = env.RubySummary }) do
    env.Patch.wrap(draws, "draw", TAG, function(original, ...)
      local shown = { menu._party and menu._party[menu._cursor], menu._loaded }
      if not shown[1] then shown = { shown[2] } end
      return Showing.during(env.slot, shown, original, ...)
    end)
  end
end

-- What reads the party's abilities on the map: Illuminate and its like,
-- Magma Armor's eggs, Swarm's cries, Lightning Rod's calls.
local function installField(env)
  local function wrap(owner, name)
    env.Patch.wrap(owner, name, TAG, function(original, ...)
      return Showing.during(env.slot, env.party(), original, ...)
    end)
  end
  for _, name in ipairs({ "onStep", "rollSweetScent", "rollRocks", "rollFishing" }) do wrap(env.Encounters, name) end
  wrap(env.Daycare, "eggCyclesToSubtract")
  wrap(env.AmbientCry, "play")
  wrap(env.MatchCall, "tryStartMatchCall")
end

-- env = { slot (Slot.lua), party(), Patch, State, Summary, EmeraldSummary,
--         RubySummary, Encounters, Daycare, AmbientCry, MatchCall }
function Showing.install(env)
  installBattle(env)
  installSummaries(env)
  installField(env)
end

return Showing
