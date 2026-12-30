-- Raises a battler's Speed where the engine asks for it: the turn's order and
-- `Engine.speedOf`, which the AI and the end of the turn use.
--
-- The engine's turn order reads the stat through a function of its own, so
-- the stat itself is raised, and only for as long as that call.
local SpeedScope = {}

-- Returns how to put the Speed back.
local function raise(battler, num, den)
  local row, key = battler.mon, "speed"
  if battler.expTransform and battler.expTransform.speed then
    row = battler.expTransform
  elseif row and not row.speed then
    key = "spe"
  end
  local speed = row and tonumber(row[key])
  if not speed then return nil end
  local raised = math.floor(speed * num / den)
  local before = row[key]
  row[key] = raised
  return function() if row[key] == raised then row[key] = before end end
end

-- Runs fn(...) with everybody's Speed as `ratio` says, and always puts it
-- back.
local function newScope(ratio)
  local running = false
  local function finish(undo, ok, ...)
    for _, f in ipairs(undo) do f() end
    running = false
    if not ok then error((...), 0) end
    return ...
  end
  return function(battlers, st, adapter, fn, ...)
    if running then return fn(...) end
    local undo = {}
    for _, battler in ipairs(battlers) do
      local num, den = ratio(battler, st, adapter)
      if num then undo[#undo + 1] = raise(battler, num, den) end
    end
    if #undo == 0 then return fn(...) end
    running = true
    return finish(undo, pcall(fn, ...))
  end
end

-- env = { Engine, Patch, battlers(state) }.  ratio(battler, state, adapter)
-- answers num, den, or nothing; the adapter may be missing.
function SpeedScope.install(env, tag, ratio)
  local scoped = newScope(ratio)
  for _, name in ipairs({ "planTurnActions", "planTurnFromActions" }) do
    env.Patch.wrap(env.Engine, name, tag, function(original, st, adapter, ...)
      return scoped(env.battlers(st), st, adapter, original, st, adapter, ...)
    end)
  end
  env.Patch.wrap(env.Engine, "speedOf", tag, function(original, battler, st, adapter, ...)
    return scoped({ battler }, st, adapter, original, battler, st, adapter, ...)
  end)
end

return SpeedScope
