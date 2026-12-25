-- Phantom Force: the user vanishes, and strikes on the next turn, through
-- Protect, which it lifts.  Nothing reaches it while it is away.
--
-- The engine's two-turn moves that hide their user (Fly, Dig, Dive,
-- Bounce) are known by number, so this one passes for Fly at the only
-- point that asks: the engine's charge turn plays the animation, looks its
-- row up, says the line and hides the user.  The wrappers below answer for
-- this move alone.
local PhantomForce = {}

local FLY = 19
local LINE = "%s vanished\ninstantly!"
local VANISH = "ADV_PHANTOM_FORCE_VANISH"  -- the first turn's animation, as a label of the pack

local function moveNumber(Moves, move)
  if move == nil then return nil end
  return tonumber(type(move) == "table" and move.numId or Moves.get(move).numId)
end

-- The engine's class of a move in progress, which it does not export.
local function contextClass(Engine)
  local stub = { displayName = function() return "" end }
  return getmetatable(Engine.newContext({}, {}, 1, nil, stub, nil, {}, {}))
end

local function wrapCharge(env, Ctx, number)
  env.Patch.wrap(Ctx, "attackAnimation", "adv_movesets.phantomforce", function(original, M, turn, ...)
    local event = original(M, turn, ...)
    if M.mnum == number and turn == 0 then M.mnum, M.advVanishing = FLY, true end
    return event
  end)
  env.Patch.wrap(Ctx, "sayId", "adv_movesets.phantomforce", function(original, M, id, fill)
    if not M.advVanishing then return original(M, id, fill) end
    M.mnum, M.advVanishing = number, nil
    M:say(LINE:format(env.State.prefixedName(M.st, M.user)))
  end)
end

-- "In the air", but Gust, Thunder and the like do not reach it.
local function wrapAccuracy(env, Ctx, number)
  env.Patch.wrap(Ctx, "accuracyCheck", "adv_movesets.phantomforce", function(original, M, ...)
    local target = M.target
    if target and target.semiInvulnerable and moveNumber(env.Moves, target.twoTurnMove) == number then
      M.ignoreOnAir = nil
    end
    return original(M, ...)
  end)
end

local function installBattle(env, number)
  local done = false
  env.Patch.wrap(env.Engine, "resolveMove", "adv_movesets.phantomforce", function(original, ...)
    if not done then
      done = true
      local Ctx = contextClass(env.Engine)
      wrapCharge(env, Ctx, number)
      wrapAccuracy(env, Ctx, number)
    end
    return original(...)
  end)
end

-- The two turns' scripts: the strike, which jumps to the vanishing one on
-- the first turn.
function PhantomForce.twoTurns(vanish, strike)
  table.insert(strike, 1, { op = "jumpifmoveturn", turn = 0, label = VANISH })
  strike.vanish = vanish
  return strike
end

local function installAnimation(env, number)
  env.Patch.wrap(env.Anim, "scriptForMove", "adv_movesets.phantomforce", function(original, id, ...)
    local script = original(id, ...)
    if tonumber(id) == number and script.vanish then env.Anim._pack.labels[VANISH] = script.vanish end
    return script
  end)
end

function PhantomForce.install(base, number)
  local env = {
    Patch = base.Patch, Moves = base.Moves, Anim = base.Anim,
    Engine = require("src.core.game3.battle.engine"),
    State = require("src.core.game3.battle.state"),
  }
  installBattle(env, number)
  installAnimation(env, number)
end

return PhantomForce
