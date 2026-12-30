-- What the trainer AI learns of the later abilities: once one of them has
-- stopped a move, or turned it to its holder's good, no trainer tries that
-- again on it (docs/dev/abilities-plan.md).  What the AI knows of Gen 3's
-- own is the engine's.
local folder = (...):gsub("[^.]+$", "")
local Traits = require(folder .. "MoveTraits")
local Absorb = require(folder .. "Absorb")

local AiEyes = {}

local TAG = "adv_items.ai"
-- What the games' own scripts take from a move that would do nothing.
AiEyes.USELESS = 10

-- A move whose point is to lower a stat, by its effect.
local function lowers(move)
  local effect = tonumber(move.effect) or -1
  return (effect >= 18 and effect <= 24) or (effect >= 58 and effect <= 64) or effect == 205
end

local function drunk(rule, move, moveType)
  return moveType == rule.type and not Traits.typeless(move) and Traits.aimed(move)
    and (rule.status or not Traits.isStatus(move))
end

-- Whether a move is wasted on who has the ability.
local STOPS = {
  OVERCOAT = Traits.powder,
  MAGIC_BOUNCE = function(move) return Traits.isStatus(move) and Traits.seenByCoat(move) ~= nil end,
  LEAF_GUARD = function(move, sunny) return sunny and Traits.givesStatus(move) end,
  CONTRARY = function(move) return Traits.isStatus(move) and lowers(move) end,
  DEFIANT = function(move) return Traits.isStatus(move) and lowers(move) end,
  BIG_PECKS = function(move)
    local effect = tonumber(move.effect)
    return effect == 19 or effect == 59
  end,
}

-- `moveType`: the move's, unless something changed it.
function AiEyes.wasted(ability, move, moveType, sunny)
  local rule = Absorb.RULES[ability]
  if rule then return drunk(rule, move, moveType) end
  return STOPS[ability] ~= nil and STOPS[ability](move, sunny) == true
end

-- The ability the battle has shown of a Pokemon, while it still has it.
local function seenOf(env, st, battler, adapter)
  local seen = st and st.advSeen and battler and st.advSeen[battler.mon]
  return seen and env.ability(battler, adapter) == seen and seen or nil
end

-- The scripts of the games' AI, a run for each move: ours counts with the
-- first of them, which is the one that throws out useless moves.
local function wrapScripts(env)
  env.Patch.wrap(env.AiVm, "run", TAG, function(original, vm, script)
    original(vm, script)
    local user, target, slot = vm.user, vm.target, vm.movesetIndex
    if script ~= vm.pack.table[1] or not target or target.side == user.side then return end
    local ability, moveId = seenOf(env, vm.st, target), user.mon.moves[slot]
    if not ability or (tonumber(moveId) or 0) == 0 then return end
    local move, sunny = env.Moves.get(moveId), env.Rules.weather.effective(vm.st, env.adapter()) == "SUN"
    if AiEyes.wasted(ability, move, tonumber(move.type), sunny) then
      vm.scores[slot] = math.max(0, vm.scores[slot] - AiEyes.USELESS)
    end
  end)
end

-- An AI that counts damage, such as Advance Difficulty's.  In the battle
-- itself the move has been stopped before its damage is worked out.
local function wrapDamage(env)
  env.Patch.wrap(env.Damage, "calc", TAG, function(original, attacker, defender, moveId, opts)
    local damage, info = original(attacker, defender, moveId, opts)
    local ad = opts and opts.adapter
    local rule = ad and attacker ~= defender and Absorb.RULES[seenOf(env, ad._st, defender, ad)]
    if not rule then return damage, info end
    local move = type(moveId) == "table" and moveId or env.Moves.get(moveId)
    if drunk(rule, move, tonumber(opts.moveType or move.type)) then return 0, info end
    return damage, info
  end)
end

-- env = { AiVm, Damage, Moves, Rules, Patch, adapter(),
--         ability(battler, adapter) }
function AiEyes.install(env)
  wrapScripts(env)
  wrapDamage(env)
end

-- For the abilities, as they show themselves.
function AiEyes.show(ad, battler, ability)
  local st = ad._st
  if not st then return end
  st.advSeen = st.advSeen or setmetatable({}, { __mode = "k" })
  st.advSeen[battler.mon or battler] = ability
end

return AiEyes
