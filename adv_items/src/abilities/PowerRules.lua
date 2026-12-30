-- The hidden abilities that change how hard a move hits
-- (docs/dev/abilities-plan.md): its power, the damage, the chance of a
-- critical hit and Low Kick's weights.  Works on the engine's own formula, so
-- the trainer AI's estimates see it too.
--
-- A rule is given x = { attacker, defender, move, moveType, power, crit,
-- weather, adapter } and answers num, den; nothing when it does not act.
local folder = (...):gsub("[^.]+$", "")
local Traits = require(folder .. "MoveTraits")

local PowerRules = {}

local TAG = "adv_items.power"
local ROCK, GROUND, STEEL, FIRE = 5, 4, 8, 10

local function statusOf(battler)
  local status = battler.status or (battler.mon and battler.mon.status)
  return status ~= 0 and status or nil
end

-- Whether nobody else has a move left to make this turn.
local function movesLast(x)
  local st = x.adapter and x.adapter._st
  if not (st and st.turnActions) then return false end
  for _, action in ipairs(st.turnActions) do
    local other = st.battlers and st.battlers[action.battler]
    if action.battler ~= x.attacker.id and action.kind == "move" and not (action.finished or action.done)
        and not (other and (other.expMovedThisTurn or x.adapter:isFainted(other))) then
      return false
    end
  end
  return true
end

-- The attacker's, on the power of its move.
PowerRules.POWER = {
  SHEER_FORCE = function(x) if Traits.added(x.move) then return 13, 10 end end,
  TECHNICIAN = function(x) if x.power <= 60 then return 3, 2 end end,
  RECKLESS = function(x) if Traits.recoil(x.move) then return 6, 5 end end,
  IRON_FIST = function(x) if Traits.punch(x.move) then return 6, 5 end end,
  SAND_FORCE = function(x)
    local fits = x.moveType == ROCK or x.moveType == GROUND or x.moveType == STEEL
    if fits and x.weather == "SAND" then return 13, 10 end
  end,
  RIVALRY = function(x, env)
    local mine, theirs = env.genderOf(x.attacker), env.genderOf(x.defender)
    if mine == "U" or theirs == "U" then return nil end
    if mine == theirs then return 5, 4 end
    return 3, 4
  end,
  ANALYTIC = function(x) if movesLast(x) then return 13, 10 end end,
  SOLAR_POWER = function(x, env)
    if x.weather == "SUN" and not env.Types.isPhysical(x.moveType) then return 3, 2 end
  end,
  TOXIC_BOOST = function(x, env)
    local status = statusOf(x.attacker)
    if (status == "PSN" or status == "TOX") and env.Types.isPhysical(x.moveType) then return 3, 2 end
  end,
}

-- The attacker's, on the damage before the types are counted.  The engine
-- multiplies by 1.5 for a move of the user's own type: 4/3 more makes it 2.
PowerRules.DAMAGE = {
  ADAPTABILITY = function(x)
    local own, now = x.attacker, x.attacker.expTransform or {}
    local first, second = now.type1 or own.type1, now.type2 or own.type2
    if not Traits.typeless(x.move) and (first == x.moveType or second == x.moveType) then return 4, 3 end
  end,
  SNIPER = function(x) if x.crit then return 3, 2 end end,
  TINTED_LENS = function(x, env)
    if Traits.typeless(x.move) then return nil end
    local own, now = x.defender, x.defender.expTransform or {}
    local _, flags = env.Types.typeCalc(x.moveType, now.type1 or own.type1, now.type2 or own.type2, nil,
      own.expIdentified)
    if flags.notVery then return 2, 1 end
  end,
}

-- The defender's.  Future Sight's damage is worked out turns before it lands.
PowerRules.GUARD = {
  MULTISCALE = function(x)
    local mon = x.defender.mon or x.defender
    local full = (tonumber(mon.hp) or 0) >= (tonumber(mon.maxHp) or 1)
    if full and tonumber(x.move.effect) ~= Traits.FUTURE_SIGHT then return 1, 2 end
  end,
  DRY_SKIN = function(x) if x.moveType == FIRE then return 5, 4 end end,
}

local function scaled(value, num, den)
  if not num then return value end
  return math.max(1, math.floor(value * num / den))
end

local function ask(rules, ability, x, env)
  local rule = rules[ability]
  if rule then return rule(x, env) end
end

local function withPower(opts, power)
  local own = {}
  for key, value in pairs(opts) do own[key] = value end
  own.power = power
  return setmetatable(own, getmetatable(opts))
end

-- Damage.base(attacker, defender, move, opts).  Its own confusion is no move
-- of the attacker's.
local function wrapBase(env)
  env.Patch.wrap(env.Damage, "base", TAG, function(original, attacker, defender, move, opts)
    opts = opts or {}
    local mine, theirs = env.ability(attacker, opts.adapter), env.ability(defender, opts.adapter)
    local ours = PowerRules.POWER[mine] or PowerRules.DAMAGE[mine] or PowerRules.GUARD[theirs]
    if attacker == defender or not ours then return original(attacker, defender, move, opts) end
    local x = {
      attacker = attacker, defender = defender, move = move, adapter = opts.adapter,
      moveType = tonumber(opts.moveType) or tonumber(move.type) or 0,
      power = tonumber(opts.power) or tonumber(move.power) or 0,
      crit = opts.crit, weather = opts.weatherKind,
    }
    local power = scaled(x.power, ask(PowerRules.POWER, mine, x, env))
    local damage = original(attacker, defender, move, withPower(opts, power))
    damage = scaled(damage, ask(PowerRules.DAMAGE, mine, x, env))
    return scaled(damage, ask(PowerRules.GUARD, theirs, x, env))
  end)
end

-- Super Luck: one step more, of the engine's four.
local function wrapCritical(env)
  env.Patch.wrap(env.Rules.crit, "stage", TAG, function(original, attacker, ...)
    local stage = original(attacker, ...)
    if env.ability(attacker) == "SUPER_LUCK" then stage = math.min(4, stage + 1) end
    return stage
  end)
end

local WEIGHT = { LIGHT_METAL = 1 / 2, HEAVY_METAL = 2 }

local function wrapWeight(env)
  env.Patch.wrap(env.Damage, "lowKickPower", TAG, function(original, mon, defender)
    local times = WEIGHT[env.ability(defender)]
    if not times then return original(mon, defender) end
    return original({ weight = math.floor(env.weightOf(mon, defender) * times) }, defender)
  end)
end

-- env = { Damage, Rules, Types, Patch, ability(battler, adapter),
--         genderOf(battler), weightOf(mon, battler) }
function PowerRules.install(env)
  wrapBase(env)
  wrapCritical(env)
  wrapWeight(env)
end

return PowerRules
