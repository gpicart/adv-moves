-- The hidden abilities of who goes first: Quick Feet, Sand Rush, Unburden
-- and Prankster (docs/dev/abilities-plan.md).
local folder = (...):gsub("[^.]+$", "")
local Traits = require(folder .. "MoveTraits")
local SpeedScope = require(folder:gsub("abilities%.$", "") .. "SpeedScope")

local SpeedRules = {}

local function weatherOf(env, st, adapter)
  if adapter then return env.weather(adapter) end
  return env.Rules.weather.kind(st and st.weather)
end

-- What each does to its holder's Speed.
SpeedRules.RATIO = {
  -- The engine cuts a paralysed Pokemon's Speed to a quarter: four times
  -- more takes that back.
  QUICK_FEET = function(_, battler)
    local status = battler.status or (battler.mon and battler.mon.status)
    if status == "PAR" then return 6, 1 end
    if status and status ~= 0 then return 3, 2 end
  end,
  SAND_RUSH = function(env, _, st, adapter)
    if weatherOf(env, st, adapter) == "SAND" then return 2, 1 end
  end,
  -- It is asked every turn: it had an item, and has none now.
  UNBURDEN = function(_, battler)
    local empty = (tonumber(battler.item) or 0) == 0
    if not empty then battler.advHadItem = true end
    if empty and battler.advHadItem then return 2, 1 end
  end,
}

local function pranks(env, battler, move)
  if not move or not battler or env.ability(battler, env.adapter()) ~= "PRANKSTER" then return 0 end
  return Traits.isStatus(env.Moves.get(move)) and 1 or 0
end

-- Speeds alone, as the engine and Trick Room (Advance Movesets) order them;
-- nil when both are as fast.
local function faster(env, st, first, second)
  local adapter = env.adapter()
  local a, b = env.Engine.speedOf(first, st, adapter), env.Engine.speedOf(second, st, adapter)
  if a == b then return nil end
  return (a > b) ~= ((st.advTrickRoom or 0) > 0)
end

-- Prankster: its status moves go one priority up.  Before every other mod's
-- say, Trick Room's too, which only turns moves of the same priority.
local function installOrder(env)
  env.hooks:wrap("battle.turn_order", function(next, _, _, _, _, c)
    local st = c and c.battle
    if not st then return next() end
    local first, second = env.State.battler(st, c.firstId), env.State.battler(st, c.secondId)
    local a, b = pranks(env, first, c.playerMove), pranks(env, second, c.enemyMove)
    if a == b then return next() end
    a, b = a + env.Moves.priority(c.playerMove), b + env.Moves.priority(c.enemyMove)
    if a ~= b then return a > b end
    local wins = faster(env, st, first, second)
    if wins == nil then return env.adapter():roll(0, 1) == 0 end
    return wins
  end, 10)
end

-- env = { Engine, Moves, State, Rules, Patch, hooks, battlers(st),
--         weather(adapter), ability(battler, adapter), adapter() }
function SpeedRules.install(env)
  SpeedScope.install(env, "adv_items.speed", function(battler, st, adapter)
    local rule = battler and SpeedRules.RATIO[env.ability(battler, adapter)]
    if rule then return rule(env, battler, st, adapter) end
  end)
  installOrder(env)
end

return SpeedRules
