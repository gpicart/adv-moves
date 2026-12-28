-- The held items that change how long, how much or how soon
-- (docs/dev/items-2-plan.md): the weather rocks, Light Clay, Big Root, Wide
-- Lens and Power Herb.  Works for both sides.
--
-- `env.held(battler)` names the new item a battler holds, or nil.
local HeldQuiet = {}

HeldQuiet.TURNS = 8

-- The engine's effect of a move -> the item that makes it last, and which
-- of the engine's lengths that is.
local LASTS = {
  EXP_WEATHER_SUNNY = { "HEAT_ROCK", "weatherDefaultTurns" },
  EXP_WEATHER_RAINY = { "DAMP_ROCK", "weatherDefaultTurns" },
  EXP_WEATHER_SANDSTORM = { "SMOOTH_ROCK", "weatherDefaultTurns" },
  EXP_WEATHER_HAIL = { "ICY_ROCK", "weatherDefaultTurns" },
  EXP_REFLECT_EFFECT = { "LIGHT_CLAY", "screenDefaultTurns" },
  EXP_LIGHT_SCREEN_EFFECT = { "LIGHT_CLAY", "screenDefaultTurns" },
}

-- The end-of-turn steps in which a Pokemon draws HP from another or from
-- the ground.
local DRAWS = { leech_seed = true, ingrain = true }

local function finish(undo, ok, ...)
  undo()
  if not ok then error((...), 0) end
  return ...
end

-- The move's effect reads its length from the engine's table: longer while
-- the holder's own move runs, and never after it.
local function wrapLengths(env)
  env.Patch.wrap(env.Effects, "run", "adv_items.lasts", function(original, id, adapter, user, ...)
    local row = LASTS[id]
    if not row or env.held(user) ~= row[1] then return original(id, adapter, user, ...) end
    local key = row[2]
    local before = env.Capabilities[key]
    env.Capabilities[key] = HeldQuiet.TURNS
    return finish(function() env.Capabilities[key] = before end, pcall(original, id, adapter, user, ...))
  end)
end

-- Whether what heals `battler` now is a draining move of its own, Leech
-- Seed or Ingrain.
local function drawing(env, attacker, battler)
  if battler == attacker then return true end
  local step = env.EffectCtx.current()
  return step ~= nil and step.opts ~= nil and DRAWS[step.opts.phase] == true
end

-- Big Root.  In a damaging move the only HP the attacker gets back is what
-- it drains: its item is this one, not a Berry or a Shell Bell.
local function wrapDrains(env)
  local attacker
  env.Patch.wrap(env.Hit, "run", "adv_items.bigroot", function(original, M)
    local before = attacker
    attacker = M.user
    return finish(function() attacker = before end, pcall(original, M))
  end)
  env.Patch.wrap(env.State, "heal", "adv_items.bigroot", function(original, battler, amount)
    if env.held(battler) == "BIG_ROOT" and drawing(env, attacker, battler) then
      amount = math.floor((tonumber(amount) or 0) * 13 / 10)
    end
    return original(battler, amount)
  end)
end

-- What a two-turn move adds to its strike when it does charge.
local STRIKE = { SKY_ATTACK = "FLINCH", BOUNCE = "PARALYSIS" }

-- Power Herb's line, once the move is said, and what the engine only does
-- on a real charging turn: Skull Bash's Defense and the added effects.
local function wrapStrike(env, charged)
  env.Patch.wrap(env.Hit, "run", "adv_items.powerherb", function(original, M)
    local move = charged[M.user]
    if not move then return original(M) end
    charged[M.user] = nil
    local ad, user = M.adapter, M.user
    M:attackString()
    ad:playAnim("general", "HELD_ITEM_EFFECT", user, user)
    ad:say(env.name(ad, user) .. " became fully\ncharged by its POWER HERB!")
    if STRIKE[move] then M.extraEffect = { eff = STRIKE[move] } end
    if move == "SKULL_BASH" and (user.stages.defense or 0) < 6 then
      env.Secondary.changeStat(ad, user, "defense", 1, { user = true, allowPtr = true })
    end
    return original(M)
  end)
end

-- Who is using a move.  The two public hooks below are given copies of the
-- battlers, which do not say who holds what now.  In a double battle the
-- engine names the user by its number.
local function watchUser(env)
  local acting
  env.Patch.wrap(env.Engine, "resolveMove", "adv_items.acting",
    function(original, user, target, move, slot, adapter, st, ...)
    local before = acting
    acting = env.State.occupant(st, user)
    return finish(function() acting = before end, pcall(original, user, target, move, slot, adapter, st, ...))
  end)
  return function() return acting end
end

local function installHooks(env, hooks, charged)
  local acting = watchUser(env)
  hooks:wrap("battle.accuracy", function(next, c)
    if env.held(acting()) == "WIDE_LENS" then c.accuracy = math.floor(c.accuracy * 11 / 10) end
    return next(c)
  end)
  hooks:wrap("battle.charge_required", function(next, c)
    local charge, user = next(c), acting()
    if charge == false or env.held(user) ~= "POWER_HERB" then return charge end
    env.use(env.adapter(), user)
    charged[user] = c.move and c.move.id or true
    return false
  end)
end

-- env = { Engine, Effects, EffectCtx, Capabilities, Hit, State, Secondary, Patch,
--         held(battler), use(adapter, battler), adapter(),
--         name(adapter, battler) }
function HeldQuiet.install(env, hooks)
  local charged = setmetatable({}, { __mode = "k" })  -- battler -> the move it does not have to charge
  wrapLengths(env)
  wrapDrains(env)
  wrapStrike(env, charged)
  installHooks(env, hooks, charged)
end

return HeldQuiet
