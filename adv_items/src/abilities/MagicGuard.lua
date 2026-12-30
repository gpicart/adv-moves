-- Magic Guard: only attacks hurt it (docs/dev/abilities-plan.md).  What
-- would hurt it some other way does not happen at all, so nothing is said
-- about it; WeatherGuard.lua has the weather.
local finish = require((...):gsub("[^.]+$", "") .. "Reading").finish

local MagicGuard = {}

local TAG = "adv_items.magicguard"
local STRUGGLE = 165

-- The step of the turn's end -> what the engine looks at to take HP.
local STEPS = { leech_seed = "expSeeded", nightmare = "expNightmare", curse = "expCursed" }
-- What answers its touch by hurting it.
local THORNS = { ROUGH_SKIN = true, AFTERMATH = true }

local function guarded(env, ad, battler) return battler and env.ability(battler, ad) == "MAGIC_GUARD" end

-- Takes a mark off the battler until the next step.  The last turn of Wrap
-- is the engine's, which says it is free.
local function hide(battler, step)
  local key = STEPS[step]
  if step == "partial_trap_chip" and (battler.expTrapTurns or 0) > 1 then
    battler.expTrapTurns, key = battler.expTrapTurns - 1, "expTrapTurns"
  end
  local value = key and battler[key]
  if not value then return nil end
  battler[key] = nil
  return function() battler[key] = value end
end

local function wrapTurnEnd(env)
  local giveBack
  local function back()
    if giveBack then giveBack() end
    giveBack = nil
  end
  env.Patch.wrap(env.Adapter, "new", TAG, function(original, ...)
    local ad = original(...)
    env.Patch.wrap(ad, "prepareFaintStep", TAG, function(own, self, battler, step)
      back()
      if guarded(env, self, battler) then giveBack = hide(battler, step) end
      return own(self, battler, step)
    end)
    return ad
  end)
  env.Patch.wrap(env.Turns, "collectEvents", TAG, function(original, ...)
    return finish(back, pcall(original, ...))
  end)
  env.Patch.wrap(env.Status, "tickChip", TAG, function(original, battler, ad)
    if guarded(env, ad, battler) then return {} end
    return original(battler, ad)
  end)
end

-- Its own move: a crash, a recoil, Liquid Ooze.  Not Struggle's.
local function wrapMoves(env)
  env.Patch.wrap(env.Hit, "run", TAG, function(original, M)
    if M.mnum == STRUGGLE or not guarded(env, M.adapter, M.user) then return original(M) end
    local ad, user, lose = M.adapter, M.user, M.adapter.applyHpLoss
    ad.applyHpLoss = function(self, battler, amount, opts)
      if battler == user and not (opts and opts.hit) then return 0 end
      return lose(self, battler, amount, opts)
    end
    return finish(function() ad.applyHpLoss = lose end, pcall(original, M))
  end)
  env.Patch.wrap(env.Secondary, "set", TAG, function(original, M, effect, ...)
    local recoil = effect == "RECOIL_25" or effect == "RECOIL_33"
    if recoil and M.mnum ~= STRUGGLE and guarded(env, M.adapter, M.user) then return false end
    return original(M, effect, ...)
  end)
  env.Patch.wrap(env.Abilities, "onDamage", TAG, function(original, M)
    if M.target and THORNS[env.ability(M.target, M.adapter)] and guarded(env, M.adapter, M.user) then return false end
    return original(M)
  end)
end

-- env = { Abilities, Adapter, Engine, Hit, Secondary, Status, Turns
--         (residuals.lua), Patch, ability(battler, adapter) }
function MagicGuard.install(env)
  wrapTurnEnd(env)
  wrapMoves(env)
  env.Patch.wrap(env.Engine, "switchInEffects", TAG, function(original, st, ad, battler, opts)
    if not (opts and opts.spikes) or not guarded(env, ad, battler) then return original(st, ad, battler, opts) end
    local own = {}
    for key, value in pairs(opts) do own[key] = value end
    own.spikes = false
    return original(st, ad, battler, own)
  end)
end

return MagicGuard
