-- What the four balls of src/Balls.lua do: when each is better than a Poke
-- Ball, and the Heal Ball's care.
--
-- The engine asks for a ball's multiplier with Catching.ballMultiplier, both
-- for the throw and for whoever shows the odds before it (Advance Battle's
-- CATCH CHANCE), and gives the player what was caught with
-- Catching.storeCaught.
local BallRules = {}

-- In the engine's tenths.
local QUICK, DUSK, DREAM = 50, 30, 40
local CAVE = 4                 -- pret's MAP_TYPE_UNDERGROUND
-- TOWN, CITY, ROUTE, UNDERWATER and OCEAN_ROUTE: a lit building has no night.
local OUTDOORS = { [1] = true, [2] = true, [3] = true, [5] = true, [6] = true }
local NIGHT, MORNING = 20, 4   -- Advance Day's night, from one hour to the other
local ASLEEP = { SLP = true, SLEEP = true }

function BallRules.isNight(hour) return hour ~= nil and (hour >= NIGHT or hour < MORNING) end

-- Whether the player has not used a turn yet.  The engine counts a turn as
-- it begins, so a throw is already inside its own and the menu is not.
function BallRules.firstTurn(state, throwing)
  local begun = tonumber(state and state.turn) or 0
  return begun - (throwing and 1 or 0) <= 0
end

local HOW = {
  QUICK_BALL = function(at) return at.firstTurn and QUICK end,
  DUSK_BALL = function(at) return (at.mapType == CAVE or at.night and OUTDOORS[at.mapType]) and DUSK end,
  DREAM_BALL = function(at) return ASLEEP[at.status] and DREAM end,
}

-- `at`: { firstTurn, mapType, night, status }; nil when the ball is no
-- better than a Poke Ball.
function BallRules.multiplier(ball, at)
  local how = HOW[ball]
  return how and how(at) or nil
end

-- While `run` goes, the ball is in the air.
local function whileThrowing(self, run, ...)
  self.throwing = true
  local result = { pcall(run, ...) }
  self.throwing = false
  if not result[1] then error(result[2], 0) end
  return unpack(result, 2, table.maxn(result))
end

-- The wild battler as the Heal Ball leaves it.  A copy: the one in the
-- battle keeps its HP bar as it was.
local function healed(env, foe)
  local mon = {}
  for key, value in pairs(foe.mon) do mon[key] = value end
  env.heal(mon)
  return setmetatable({ mon = mon }, { __index = foe })
end

-- env = { Catching, Patch, PLAIN, ballOf(item), mapType(),
-- isNight(session), heal(mon) }
function BallRules.install(env)
  local self, Catching, wrap = { throwing = false }, env.Catching, env.Patch.wrap
  wrap(Catching, "tryCatch", "adv_items.balls", function(original, ...) return whileThrowing(self, original, ...) end)
  wrap(Catching, "ballMultiplier", "adv_items.balls", function(original, item, foe, state, session)
    local ball = env.ballOf(item)
    if not ball then return original(item, foe, state, session) end
    local status = foe and (foe.status or foe.mon and foe.mon.status)
    return BallRules.multiplier(ball, {
      firstTurn = BallRules.firstTurn(state, self.throwing),
      mapType = env.mapType(),
      night = env.isNight(session),
      status = status and tostring(status):upper(),
    }) or env.PLAIN
  end)
  wrap(Catching, "storeCaught", "adv_items.balls", function(original, session, foe, item, ...)
    if env.ballOf(item) == "HEAL_BALL" and foe and foe.mon then foe = healed(env, foe) end
    return original(session, foe, item, ...)
  end)
  return self
end

return BallRules
