-- What a battler's ability is, by the engine's name for it, with a battle
-- at hand (its adapter) or without: the trainer AI works out its damage with
-- no adapter.
local Reading = {}

-- `abilityById`: the engine's names, ours among them (Names.lua).
function Reading.new(abilityById)
  return function(battler, adapter)
    if not battler then return nil end
    if adapter and adapter.abilityOf then return adapter:abilityOf(battler) end
    if battler.expTracedAbility then return battler.expTracedAbility end
    if battler.expAbilitySuppressed then return nil end
    local mon = battler.mon or battler
    local id = battler.ability or mon.ability or mon.abilityId
    return abilityById[tonumber(id)] or id
  end
end

-- Runs `undo` after a protected call, passes its error on or its answers.
function Reading.finish(undo, ok, ...)
  undo()
  if not ok then error((...), 0) end
  return ...
end

return Reading
