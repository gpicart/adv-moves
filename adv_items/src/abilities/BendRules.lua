-- The hidden abilities that bend a rule for one move: Unaware, Infiltrator,
-- Friend Guard, Protean and Magic Bounce (docs/dev/abilities-plan.md).
-- Telepathy is in Blocks.lua.
local folder = (...):gsub("[^.]+$", "")
local Traits = require(folder .. "MoveTraits")
local finish = require(folder .. "Reading").finish

local BendRules = {}

local TAG = "adv_items.bend"
local MYSTERY = 9

-- The battler's stages with some at nothing; what is written on them stays.
local function flat(battler, names)
  local own, view = battler.stages or {}, {}
  for _, name in ipairs(names) do view[name] = 0 end
  battler.stages = setmetatable({}, { __newindex = own,
    __index = function(_, key) return view[key] or own[key] end })
  return function() battler.stages = own end
end

-- Runs fn while each of the two does not see what Unaware ignores.
local function unaware(env, ad, attacker, defender, hits, dodges, fn)
  local undo = {}
  if env.ability(defender, ad) == "UNAWARE" then undo[#undo + 1] = flat(attacker, hits) end
  if env.ability(attacker, ad) == "UNAWARE" then undo[#undo + 1] = flat(defender, dodges) end
  if #undo == 0 then return fn() end
  return finish(function() for _, back in ipairs(undo) do back() end end, pcall(fn))
end

local function wrapUnaware(env)
  env.Patch.wrap(env.Damage, "base", TAG, function(original, attacker, defender, move, opts)
    if attacker == defender then return original(attacker, defender, move, opts) end
    return unaware(env, opts and opts.adapter, attacker, defender, { "attack", "spAtk" }, { "defense", "spDef" },
      function() return original(attacker, defender, move, opts) end)
  end)
end

-- The engine's check is a method of each move.
local function aim(env, M)
  local check = M.accuracyCheck
  M.accuracyCheck = function(self, ...)
    local args, count = { ... }, select("#", ...)
    if not self.target or self.target == self.user then return check(self, ...) end
    return unaware(env, self.adapter, self.user, self.target, { "accuracy" }, { "evasion" },
      function() return check(self, unpack(args, 1, count)) end)
  end
end

-- What stands before the target is not there while the move lasts.  Brick
-- Break still finds the walls it breaks.
local function infiltrate(env, M, body)
  local target, side = M.target, M.adapter:ownSide(M.target) or {}
  local walls = { "expSafeguardTurns", "expMistTurns" }
  if tonumber(M.move.effect) ~= env.Effect.BRICK_BREAK then
    walls[3], walls[4] = "expReflectTurns", "expLightScreenTurns"
  end
  local before, doll = {}, target.substituteHP
  for _, key in ipairs(walls) do before[key], side[key] = side[key], nil end
  target.substituteHP = nil
  return finish(function()
    for key, value in pairs(before) do side[key] = value end
    target.substituteHP = doll
  end, pcall(body, M))
end

-- Once each time it comes in, on the first move that is of another type.
local function protean(env, M)
  local user, ad, kind = M.user, M.adapter, tonumber(M.move.type)
  if user.advProtean or env.ability(user, ad) ~= "PROTEAN" or Traits.typeless(M.move) or Traits.calls(M.move) then
    return
  end
  if tonumber(M.move.effect) == env.Effect.HIDDEN_POWER then kind = select(2, env.Damage.hiddenPower(user.mon)) end
  if kind == MYSTERY or (user.type1 == kind and (user.type2 or kind) == kind) then return end
  user.advProtean, user.type1, user.type2 = true, kind, nil
  if user.expTransform then user.expTransform.type1, user.expTransform.type2 = kind, kind end
  M:attackString()
  ad:sayText("STRINGID_PKMNCHANGEDTYPEWITH",
    { def = user, defAbility = env.Abilities.id("PROTEAN"), buff1 = env.Types.name(kind) })
end

-- As if it had just used Magic Coat, whose words are its own.  In a double
-- battle the move goes on to the next one from who used it.
local function bounce(env, M, body)
  local user, target, uname, tname, slot, noPP = M.user, M.target, M.uname, M.tname, M.slot, M.noPP
  local move, say = M.move, rawget(M, "sayId")
  M.move = setmetatable({ flags = Traits.seenByCoat(move) }, { __index = move })
  target.expMagicCoat = true
  env.show(M.adapter, target, "MAGIC_BOUNCE")
  M.sayId = function(self, id, fill)
    if id == "STRINGID_PKMNMOVEBOUNCED" then
      return self.adapter:say(("%s's MAGIC BOUNCE\nsent the move back!"):format(env.name(self.adapter, target)))
    end
    return getmetatable(self).__index.sayId(self, id, fill)
  end
  return finish(function()
    M.user, M.target, M.uname, M.tname, M.slot, M.noPP = user, target, uname, tname, slot, noPP
    M.move, M.sayId, M.opts.bounced, target.expMagicCoat = move, say, nil, nil
  end, pcall(body, M))
end

local function bounces(env, M)
  local target = M.target
  return target and target ~= M.user and not M.opts.bounced and not target.expMagicCoat and not target.semiInvulnerable
    and Traits.isStatus(M.move) and Traits.seenByCoat(M.move) and env.ability(target, M.adapter) == "MAGIC_BOUNCE"
end

local function wrapMoves(env)
  env.Patch.wrap(env.Engine, "forEachTarget", TAG, function(original, M, body)
    protean(env, M)
    aim(env, M)
    return original(M, function(m)
      local target = m.target
      if bounces(env, m) then return bounce(env, m, body) end
      if target and target.side ~= m.user.side and env.ability(m.user, m.adapter) == "INFILTRATOR" then
        return infiltrate(env, m, body)
      end
      return body(m)
    end)
  end)
end

-- Three quarters for the partner of whoever has Friend Guard.
local function wrapFriend(env)
  env.Patch.wrap(env.Damage, "calc", TAG, function(original, attacker, defender, move, opts)
    local damage, info = original(attacker, defender, move, opts)
    local ad = opts and opts.adapter
    if not ad or not ad._st.double or damage <= 1 or info.fixed or info.setDamage then return damage, info end
    local friend = env.State.battler(ad._st, env.State.PARTNER(env.State.idOf(defender)))
    if friend and friend ~= attacker and not ad:isFainted(friend) and env.ability(friend, ad) == "FRIEND_GUARD" then
      damage = math.floor(damage * 3 / 4)
    end
    return damage, info
  end)
end

-- env = { Abilities, Damage, Engine, Effect (effect_ids.lua), State, Types,
--         Patch, ability(battler, adapter), name(adapter, battler),
--         show(adapter, battler, ability) }
function BendRules.install(env)
  wrapUnaware(env)
  wrapMoves(env)
  wrapFriend(env)
end

return BendRules
