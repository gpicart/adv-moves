-- The hidden abilities of coming in and leaving: Frisk, Anticipation,
-- Unnerve's line, Imposter and Regenerator (docs/dev/abilities-plan.md).
local EntryRules = {}

local TAG = "adv_items.entry"
local TRANSFORM = 144

-- The foes still standing.
local function foes(env, ad, battler)
  local out = {}
  for _, other in ipairs(env.battlers(ad._st)) do
    local here = env.State.isPresent(ad._st, env.State.idOf(other)) and not ad:isFainted(other)
    if here and other.side ~= battler.side then
      out[#out + 1] = other
    end
  end
  return out
end

-- The one in front, or its partner if that place is empty.
local function facing(env, ad, battler)
  local across = env.State.idOf(battler)
  across = across % 2 == 0 and across + 1 or across - 1
  local list = foes(env, ad, battler)
  for _, foe in ipairs(list) do if env.State.idOf(foe) == across then return foe end end
  return list[1]
end

-- Hidden Power by the type it has for whoever knows it.
local function threatens(env, battler, foe, number)
  local move = env.Moves.get(number)
  local kind = tonumber(move.type)
  if tonumber(move.effect) == env.Effect.HIDDEN_POWER then kind = select(2, env.Damage.hiddenPower(foe.mon)) end
  if tonumber(move.effect) == env.OHKO then return true end
  if (tonumber(move.power) or 0) == 0 then return false end
  local _, _, times = env.Types.typeCalc(kind, battler.type1, battler.type2)
  return times > 1
end

-- As the move Transform, picture and all, and then what its new ability does
-- on coming in.
local function copy(env, ad, battler, comeIn)
  local foe = facing(env, ad, battler)
  if not foe or battler.transformed or foe.transformed or foe.semiInvulnerable or (foe.substituteHP or 0) > 0 then
    return false
  end
  env.Special.transform({ adapter = ad, user = battler, target = foe, opts = { isMoveContext = true,
    attackAnimation = function()
      ad:pushEvent({ kind = "move", moveId = TRANSFORM, attacker = battler.side, target = foe.side,
        attackerId = env.State.idOf(battler), targetId = env.State.idOf(foe), turn = 0 })
    end } })
  comeIn(ad, battler)
  return true
end

-- Each answers true when it did something.
EntryRules.RULES = {
  FRISK = function(env, ad, battler)
    local did = false
    for _, foe in ipairs(foes(env, ad, battler)) do
      local item = tonumber(foe.item) or 0
      if item ~= 0 then
        local me, them = env.name(ad, battler), env.name(ad, foe)
        ad:say(("%s frisked %s\nand found its %s!"):format(me, them, env.itemName(item)))
        did = true
      end
    end
    return did
  end,
  ANTICIPATION = function(env, ad, battler)
    for _, foe in ipairs(foes(env, ad, battler)) do
      for slot = 1, 4 do
        local number = foe.mon.moves and tonumber(foe.mon.moves[slot]) or 0
        if number ~= 0 and threatens(env, battler, foe, number) then
          ad:say(("%s shuddered\nwith ANTICIPATION!"):format(env.name(ad, battler)))
          return true
        end
      end
    end
    return false
  end,
  UNNERVE = function(env, ad, battler)
    ad:say(("%s's UNNERVE\nkeeps its foes from eating BERRIES!"):format(env.name(ad, battler)))
    return true
  end,
  IMPOSTER = copy,
}

-- A third of its HP, unseen: it is on its way out.  The engine may ask twice.
local function wrapLeaving(env)
  env.Patch.wrap(env.Abilities, "switchOut", TAG, function(original, ad, battler)
    local rests = battler and env.ability(battler, ad) == "REGENERATOR" and not ad:isFainted(battler)
    if rests and not battler.advRested then
      battler.advRested = true
      env.State.heal(battler, math.floor(ad:maxHp(battler) / 3))
      return true
    end
    return original(ad, battler)
  end)
end

-- env = { Abilities, Damage, Effect, Moves, Types, Special, State, OHKO, Patch,
--         ability(battler, adapter), battlers(state),
--         name(adapter, battler), itemName(item) }
function EntryRules.install(env)
  env.Patch.wrap(env.Abilities, "switchIn", TAG, function(original, ad, battler)
    local rule = battler and not ad:isFainted(battler) and EntryRules.RULES[env.ability(battler, ad)]
    if not rule or (ad._st.ghostBattle and not ad._st.ghostUnveiled) then return original(ad, battler) end
    return rule(env, ad, battler, env.Abilities.switchIn)
  end)
  wrapLeaving(env)
end

return EntryRules
