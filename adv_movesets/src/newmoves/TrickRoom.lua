-- Trick Room, as in the later games: for five turns, the one it is used in
-- included, of two moves of the same priority the slower Pokemon's goes
-- first.  Used again meanwhile, it ends it.  Quick Claw still lets its
-- holder go first, and a tie is still a coin flip.
--
--   the turn order   the public hook battle.turn_order
--   the count        st.advTrickRoom, down at the end of every turn
--   the trainers     use it when the slower one, or to end it as the faster
local TrickRoom = {}

TrickRoom.TURNS = 5
local QUICK_CLAW = 0xFFFFFFFF  -- the speed the engine gives a Quick Claw that works
local START = "%s twisted\nthe dimensions!"
local FINISH = "The twisted dimensions\nreturned to normal!"

function TrickRoom.active(st) return st ~= nil and (st.advTrickRoom or 0) > 0 end

local function finish(st, adapter)
  st.advTrickRoom = nil
  adapter:say(FINISH)
end

-- The move's rule.
function TrickRoom.use(M)
  M:attackAnimation()
  if TrickRoom.active(M.st) then return finish(M.st, M.adapter) end
  M.st.advTrickRoom = TrickRoom.TURNS
  local State = require("src.core.game3.battle.state")
  M.adapter:say(START:format(State.prefixedName(M.st, M.user)))
end

function TrickRoom.tick(adapter)
  local st = adapter._st
  if not TrickRoom.active(st) then return end
  st.advTrickRoom = st.advTrickRoom - 1
  if st.advTrickRoom <= 0 then finish(st, adapter) end
end

-- true or false when Trick Room decides that `a` goes before `b`; nil when
-- the engine's own rule stands.
function TrickRoom.first(speedA, speedB)
  if speedA == speedB or speedA == QUICK_CLAW or speedB == QUICK_CLAW then return nil end
  return speedA < speedB
end

-- Whether twisting (or untwisting) the dimensions helps `user` now.
function TrickRoom.helps(active, userSpeed, targetSpeed)
  if userSpeed == targetSpeed then return false end
  return (userSpeed < targetSpeed) ~= active
end

local function installOrder(env)
  local function speed(who, st, adapter) return env.Engine.speedOf(who, st, adapter) end
  env.hooks:wrap("battle.turn_order", function(next, a, _, b, _, c)
    local st = c and c.battle
    if not TrickRoom.active(st) or env.Moves.priority(c.playerMove) ~= env.Moves.priority(c.enemyMove) then
      return next()
    end
    local adapter = env.adapter()
    local first = TrickRoom.first(speed(a, st, adapter), speed(b, st, adapter))
    if first == nil then return next() end
    return first
  end, 0, "adv_movesets")
end

-- The trainers' scores start at 100, and the engine takes the best one.
local function installAi(env, number)
  env.Patch.wrap(env.ModBattle, "applyLayers", "adv_movesets.trickroom", function(original, ...)
    local st, user, target, _, scores, bad = ...
    for slot = 1, 4 do
      local move = user.mon.moves and user.mon.moves[slot]
      if move and target and env.Moves.get(move).numId == number and not bad[slot] then
        local adapter = env.adapter()
        local helps = TrickRoom.helps(TrickRoom.active(st),
          env.Engine.speedOf(user, st, adapter), env.Engine.speedOf(target, st, adapter))
        scores[slot] = scores[slot] + (helps and 2 or -20)
      end
    end
    return original(...)
  end)
end

function TrickRoom.install(base, number)
  local env = {
    Patch = base.Patch, Moves = base.Moves, ModBattle = base.ModBattle,
    Engine = require("src.core.game3.battle.engine"),
    hooks = require("src.mods.Runtime").hooks,
    adapter = function() return require("src.core.game3.battle")._adapter end,
  }
  installOrder(env)
  installAi(env, number)
  require("src.core.game3.battle.residuals").register("perish_song", function(ctx) TrickRoom.tick(ctx.adapter) end)
end

return TrickRoom
