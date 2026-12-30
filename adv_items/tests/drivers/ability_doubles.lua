-- Driver: the hidden abilities that need a partner, in a real Gen 3 double
-- battle (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/ability_doubles.lua
-- Prints PASS/FAIL lines.
local K = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_items/tests/drivers/ability_kit.lua")
local E, A, check, reset, heard = K.E, K.A, K.check, K.reset, K.heard

local TACKLE, GROWL = 33, 45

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
  other.type1, other.type2, other.stages, other.ability = 0, 0, {}, K.PLAIN
  E.me.stages.accuracy = 6
  E.Engine.resolveMove(E.me, E.them, GROWL, 1, E.ad, E.st, {})
  check((E.them.stages.attack or 0) == 0 and other.stages.attack == -1, "PRANKSTER's Growl: not the Dark one")
end

return K.driver({ checkHealer, checkOrder, checkGrowl }, true)
