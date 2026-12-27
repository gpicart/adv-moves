-- Air Balloon (docs/dev/items-2-plan.md): its holder floats, so Ground
-- moves, Spikes, Toxic Spikes and Arena Trap do not reach it.  It is said
-- as the holder comes in, so the trainer AI knows it.  What pops it is
-- src/HeldAnswers.lua's.
--
-- The engine knows two ways of floating, the Flying type and Levitate, and
-- asks about them in several places.  The holder answers as one of them
-- there and nowhere else: its own ability and types go on.
--
-- `env.held(battler)` names the new item a battler holds, or nil.
local HeldAir = {}

local TAG = "adv_items.airballoon"

local function finish(undo, ok, ...)
  undo()
  if not ok then error((...), 0) end
  return ...
end

-- Ingrain's roots hold it on the ground.
local function floats(env, battler)
  return env.held(battler) == "AIR_BALLOON" and not battler.expIngrain
end

-- Ground damage, for the hit and for the AI's estimates: no effect.
local function wrapDamage(env)
  env.Patch.wrap(env.Damage, "calc", TAG, function(original, attacker, defender, ...)
    local damage, info = original(attacker, defender, ...)
    local moveType = info and tonumber(info.moveType or (info.move and info.move.type))
    if moveType ~= env.Types.ID.GROUND or info.status or not floats(env, defender) then return damage, info end
    info.effectiveness = 0
    info.typeFlags = { super = false, notVery = false, immune = true }
    return 0, info
  end)
end

-- The AI's scripts ask by the target's types alone.
local function wrapScripts(env)
  local target
  for _, name in ipairs({ "if_type_effectiveness", "get_highest_type_effectiveness" }) do
    env.Patch.wrap(env.AiCmds.CMD, name, TAG, function(original, vm, ...)
      target = vm.target
      return finish(function() target = nil end, pcall(original, vm, ...))
    end)
  end
  env.Patch.wrap(env.Types, "aiTypeCalcUnits", TAG, function(original, moveType, ...)
    if target and moveType == env.Types.ID.GROUND and floats(env, target) then
      return env.Types.AI_EFFECTIVENESS.x0
    end
    return original(moveType, ...)
  end)
end

-- Fissure asks about the matchup and right after it about Levitate: the
-- first question arms the second one's answer (`air.fissure`).
local function wrapFissure(env, air)
  local using = false
  env.Patch.wrap(env.Engine, "resolveMove", TAG, function(original, user, target, move, ...)
    local before, row = using, env.move(move)
    using = tonumber(row.effect) == env.OHKO and tonumber(row.type) == env.Types.ID.GROUND
    return finish(function() using, air.fissure = before, false end, pcall(original, user, target, move, ...))
  end)
  env.Patch.wrap(env.Types, "typeCalc", TAG, function(original, ...)
    local damage, flags, product = original(...)
    air.fissure = using and not flags.immune
    return damage, flags, product
  end)
end

-- What each battle's adapter answers.  Only Spikes and Toxic Spikes ask it
-- for the Flying type.
local function wrapAnswers(env, air)
  env.Patch.wrap(env.Adapter, "new", TAG, function(original, ...)
    local ad = original(...)
    env.Patch.wrap(ad, "hasType", TAG, function(own, self, battler, typeId)
      if typeId == env.Types.ID.FLYING and battler and floats(env, battler) then return true end
      return own(self, battler, typeId)
    end)
    env.Patch.wrap(ad, "abilityOf", TAG, function(own, self, battler)
      if not battler or not (air.fissure or air.leaving == battler) or not floats(env, battler) then
        return own(self, battler)
      end
      air.fissure = false
      return "LEVITATE"
    end)
    return ad
  end)
end

-- Arena Trap, for whoever wants to leave.
local function wrapLeaving(env, air)
  env.Patch.wrap(env.Abilities, "escapeBlocker", TAG, function(original, ad, battler)
    air.leaving = battler
    return finish(function() air.leaving = nil end, pcall(original, ad, battler))
  end)
  -- Teleport looks at the ability itself, and lets Run Away go first.
  env.Patch.wrap(env.Effects, "run", TAG, function(original, id, ad, user, ...)
    if id ~= "EXP_TELEPORT_EFFECT" or ad:abilityOf(user) == "RUN_AWAY" then return original(id, ad, user, ...) end
    air.leaving = user
    return finish(function() air.leaving = nil end, pcall(original, id, ad, user, ...))
  end)
end

local function announce(env, ad, battler)
  if not battler or ad:isFainted(battler) or env.held(battler) ~= "AIR_BALLOON" then return false end
  ad:say(env.name(ad, battler) .. " floats in the\nair with its AIR BALLOON!")
  return true
end

local function wrapEntries(env)
  env.Patch.wrap(env.Engine, "switchInEffects", TAG, function(original, st, ad, battler, opts)
    local did = original(st, ad, battler, opts)
    if not ad or (st and st.over) then return did end
    return announce(env, ad, battler) or did
  end)
  env.Patch.wrap(env.Engine, "battleStartEffects", TAG, function(original, st, ad)
    local did = original(st, ad)
    for _, battler in ipairs(ad:activeBattlers()) do did = announce(env, ad, battler) or did end
    return did
  end)
end

-- env = { Engine, Damage, Types, AiCmds, Adapter, Abilities, Effects, Patch, OHKO,
--         held(battler), move(id), name(adapter, battler) }
function HeldAir.install(env)
  local air = {}
  wrapDamage(env)
  wrapScripts(env)
  wrapFissure(env, air)
  wrapAnswers(env, air)
  wrapLeaving(env, air)
  wrapEntries(env)
end

return HeldAir
