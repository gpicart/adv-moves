-- What a new move does in battle beyond its native effect.  A record may
-- have (all optional; M is the engine's move in progress, fx is Fx.lua):
--
--   before(M, fx)   as the move starts.  Return "fail" to stop it with "But
--                   it failed!".  May set M.accOverride (accuracy),
--                   M.ignoreOnAir, M.ignoreUnderground, M.ignoreUnderwater.
--   after(M, fx)    once, after a hit landed, before anyone faints: it runs
--                   on a knock-out too.
--   powerRule(attacker, defender, opts)
--                   the power for this hit; the AI's estimates ask it too,
--                   so it must change nothing.  opts: adapter, st, weather.
--   battlers(attacker, defender, fx)
--                   other stats for the damage formula: two battlers, or
--                   stand-ins from fx.view.
--   status(M, fx)   a status move's whole effect.  It calls
--                   M:attackAnimation() once it is sure to work, then acts;
--                   or returns "fail" for "But it failed!".
local Rules = {}

local function recordOf(set, move)
  local number = type(move) == "table" and move.numId or move
  return set.byNumber[tonumber(number) or -1]
end

-- The engine faints the target right after a hit's effects, through
-- M:tryFaintTarget(): the one point after the damage of every kind of hit
-- (single, multiple, Triple Kick).
local function hookAfter(M, rec, fx)
  if not rec.after then return end
  local faint, done = M.tryFaintTarget, false
  M.tryFaintTarget = function(self, ...)
    if not done and not self.noEffect and (self.hitsLanded or 0) > 0 then
      done = true
      rec.after(self, fx)
    end
    return faint(self, ...)
  end
  return function() M.tryFaintTarget = nil end
end

local function wrapHit(env, set)
  env.Patch.wrap(env.Hit, "run", "adv_movesets.newmoves", function(original, M)
    local rec = recordOf(set, M.move)
    if not rec then return original(M) end
    if rec.before and rec.before(M, env.Fx) == "fail" then return env.Fx.fail(M) end
    M.hitsLanded = 0  -- a spread move comes here once per target
    local unhook = hookAfter(M, rec, env.Fx)
    original(M)
    if unhook then unhook() end
  end)
end

local function wrapDamage(env, set)
  local wrap = env.Patch.wrap
  wrap(env.Damage, "calc", "adv_movesets.newmoves", function(original, attacker, defender, move, opts)
    local rec = recordOf(set, move)
    if rec and rec.powerRule and not (opts and opts.power) then
      local own = setmetatable({}, { __index = opts })
      for k, v in pairs(opts or {}) do own[k] = v end
      own.power = rec.powerRule(attacker, defender, own)
      opts = own
    end
    return original(attacker, defender, move, opts)
  end)
  wrap(env.Damage, "base", "adv_movesets.newmoves", function(original, attacker, defender, move, opts)
    local rec = recordOf(set, move)
    if rec and rec.battlers then attacker, defender = rec.battlers(attacker, defender, env.Fx) end
    return original(attacker, defender, move, opts)
  end)
end

-- The registry's effect plays the move's animation after its rule, so the
-- stat arrows would come first: the rule plays it, and only once.
local function runStatus(M, rec, fx, original, record)
  local play, played = M.attackAnimation, false
  M.attackAnimation = function(self, ...)
    if played then return end
    played = true
    return play(self, ...)
  end
  local own = setmetatable({ run = function()
    if rec.status(M, fx) ~= "fail" then return {} end
    M.adapter:sayFail()
    return { failed = true }
  end }, { __index = record })
  local handled = original(M, own)
  M.attackAnimation = nil
  return handled
end

local function wrapStatus(env, set)
  env.Patch.wrap(env.ModBattle, "runPrimary", "adv_movesets.newmoves", function(original, M, record)
    local rec = recordOf(set, M.move)
    if not (rec and rec.status) then return original(M, record) end
    return runStatus(M, rec, env.Fx, original, record)
  end)
end

-- env = { Hit, Damage, ModBattle, Patch, Fx }
function Rules.install(env, set)
  wrapStatus(env, set)
  wrapHit(env, set)
  wrapDamage(env, set)
end

return Rules
