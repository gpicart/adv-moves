-- Driver: the hidden abilities that need a partner, in a real Gen 3 double
-- battle (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/ability_doubles.lua
-- Prints PASS/FAIL lines.
local K = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_items/tests/drivers/ability_kit.lua")
local E, A, check, reset, heard = K.E, K.A, K.check, K.reset, K.heard

local TACKLE, GROWL, SURF, WATER_GUN, EARTHQUAKE = 33, 45, 57, 55, 89

local function checkHealer()
  local partner = E.st.battlers[2]
  local function turn(ability, dice)
    reset({ ability = ability })
    E.ad:clearStatus(partner)
    partner.status, partner.mon.status = "PAR", "PAR"
    local roll = E.ad.roll
    E.ad.roll = function() return dice end
    E.Abilities.endTurn(E.ad, E.me)
    E.ad.roll = roll
    return E.ad:status(partner)
  end
  check(turn(A.HEALER, 2) == nil and heard("HEALER"), "HEALER cures its partner")
  check(turn(A.HEALER, 3) == "PAR", "three times in ten")
  check(turn(K.PLAIN, 0) == "PAR", "nobody else does")
  E.ad:clearStatus(partner)
end

local function checkOrder()
  reset({ ability = A.PRANKSTER })
  for id = 0, 3 do E.st.battlers[id].mon.speed = 100 + id end
  local chosen = {}
  for id = 0, 3 do chosen[id] = { kind = "move", move = id == 0 and GROWL or TACKLE, slot = 1 } end
  local plan = E.Engine.planTurnActions(E.st, E.ad, chosen)
  check(plan[1].battler == 0 and plan[2].battler == 3, "PRANKSTER goes first of the four, and the rest by Speed")
end

local function checkGrowl()
  reset({ ability = A.PRANKSTER, theirs = 17 })
  local other = E.st.battlers[3]
  other.type1, other.type2, other.stages, other.ability = 0, 0, K.level(), K.PLAIN
  E.me.stages.accuracy = 6
  E.Engine.resolveMove(E.me, E.them, GROWL, 1, E.ad, E.st, {})
  check((E.them.stages.attack or 0) == 0 and other.stages.attack == -1, "PRANKSTER's Growl: not the Dark one")
end

-- My Water Gun at the first foe; the other one, or my own partner, draws it.
local function checkDrain()
  local other, partner = E.st.battlers[3], E.st.battlers[2]
  local function aim(move, ability, holder)
    reset()
    other.ability, partner.ability, other.stages, partner.stages = K.PLAIN, K.PLAIN, K.level(), K.level()
    holder.ability, E.me.stages.accuracy = ability, 6
    E.ad:setHp(other, E.ad:maxHp(other))
    E.ad:setHp(partner, E.ad:maxHp(partner))
    E.Engine.resolveMove(E.me, E.them, move, 1, E.ad, E.st, {})
    return 998 - E.them.mon.hp, holder.stages.spAtk or 0
  end
  local dealt, up = aim(WATER_GUN, A.STORM_DRAIN, other)
  check(dealt == 0 and up == 1 and heard("STRINGID_PKMNSXTOOKATTACK"), "STORM_DRAIN draws Water Gun")
  dealt, up = aim(WATER_GUN, A.STORM_DRAIN, partner)
  check(dealt == 0 and up == 1, "from its own partner too")
  dealt, up = aim(SURF, A.STORM_DRAIN, other)
  check(dealt > 0 and up == 1, "Surf goes to everybody, and does nothing to it")
  dealt = aim(TACKLE, A.STORM_DRAIN, other)
  check(dealt > 0, "Tackle goes where it was aimed")
  dealt = aim(WATER_GUN, K.PLAIN, other)
  check(dealt > 0 and not heard("STRINGID_PKMNSXTOOKATTACK"), "and Water Gun, with nobody to draw it")
end

-- Everybody as new, and their abilities by place.
local function place(abilities)
  reset()
  for id = 0, 3 do
    local battler = E.st.battlers[id]
    battler.type1, battler.type2, battler.stages, battler.ability = 0, 0, K.level(), abilities[id] or K.PLAIN
    battler.fainted, battler._faintAnnounced = nil, nil
    E.ad:setHp(battler, E.ad:maxHp(battler))
  end
  E.me.stages.accuracy = 6
end

local function checkPartners()
  local partner = E.st.battlers[2]
  local function quake(ability)
    place({ [2] = ability })
    E.Engine.resolveMove(E.me, E.them, EARTHQUAKE, 1, E.ad, E.st, {})
    return E.ad:maxHp(partner) - E.ad:hp(partner)
  end
  check(quake() > 0, "my Earthquake hurts my partner")
  check(quake(A.TELEPATHY) == 0 and heard("TELEPATHY") and E.them.mon.hp < 999, "TELEPATHY keeps it out of the way")
  local function hit(ability)
    place({ [3] = ability })
    return (E.Damage.calc(E.me, E.them, E.Moves.get(TACKLE), { forceCrit = false, noRandom = true, adapter = E.ad,
      st = E.st }))
  end
  K.near(hit(A.FRIEND_GUARD), hit() * 3 / 4, "FRIEND_GUARD")
end

-- Whoever stands first drinks it, the games' own too, and the move goes on.
local function checkDrinks()
  local other = E.st.battlers[3]
  for _, ability in ipairs({ "WATER_ABSORB", "DRY_SKIN", "STORM_DRAIN" }) do
    place({ [1] = A[ability] })
    E.Engine.resolveMove(E.me, E.them, SURF, 1, E.ad, E.st, {})
    check(E.them.mon.hp >= 998 and E.ad:hp(other) < E.ad:maxHp(other), ability .. ": Surf still hits the other one")
    place({ [1] = A[ability], [3] = A[ability] })
    E.Engine.resolveMove(E.me, E.them, SURF, 1, E.ad, E.st, {})
    check(E.ad:hp(other) == E.ad:maxHp(other), "and neither, if both drink")
  end
end

local function checkBounce()
  local other, partner = E.st.battlers[3], E.st.battlers[2]
  place({ [1] = A.MAGIC_BOUNCE })
  E.Engine.resolveMove(E.me, E.them, GROWL, 1, E.ad, E.st, {})
  check(E.me.stages.attack == -1 and E.them.stages.attack == 0, "MAGIC_BOUNCE sends Growl back")
  check(other.stages.attack == -1 and partner.stages.attack == 0, "and the other foe hears it all the same")
end

return K.driver({ checkHealer, checkOrder, checkGrowl, checkDrain, checkPartners, checkDrinks, checkBounce }, true)
