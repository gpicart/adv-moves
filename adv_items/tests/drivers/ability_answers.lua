-- Driver: the hidden abilities that answer a hit or a change of stat stages
-- in a real Gen 3 battle (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/ability_answers.lua
-- Whole moves, with the ability and without it.  Prints PASS/FAIL lines.
local K = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_items/tests/drivers/ability_kit.lua")
local E, A, check, reset, use, heard, lowest = K.E, K.A, K.check, K.reset, K.use, K.heard, K.lowest

local FIRE, PSYCHIC = 10, 14
local TACKLE, GROWL, LEER, BITE, EMBER, SWORDS_DANCE, ABSORB, SURF = 33, 45, 43, 44, 52, 14, 71, 57
local SAND_ATTACK, SPORE, LEECH_SEED, TICKLE, SUPERPOWER, SWAGGER, FEINT_ATTACK = 28, 147, 73, 321, 276, 207, 185
local SITRUS = 142

local function stage(battler, stat) return battler.stages[stat] or 0 end
local function highest(_, high) return high end

local function checkTypes()
  use(BITE, { guard = A.RATTLED, theirs = FIRE }, highest)
  check(stage(E.them, "speed") == 1 and heard("RATTLED"), "RATTLED: Bite raises Speed")
  use(TACKLE, { guard = A.RATTLED }, highest)
  check(stage(E.them, "speed") == 0, "RATTLED: Tackle does not")
  use(FEINT_ATTACK, { guard = A.JUSTIFIED, theirs = FIRE })
  check(stage(E.them, "attack") == 1 and heard("JUSTIFIED"), "JUSTIFIED: Feint Attack raises Attack")
  use(EMBER, { guard = A.JUSTIFIED })
  check(stage(E.them, "attack") == 0, "JUSTIFIED: Ember does not")
end

local function checkWeakArmor()
  use(TACKLE, { guard = A.WEAK_ARMOR })
  check(stage(E.them, "defense") == -1 and stage(E.them, "speed") == 2, "WEAK_ARMOR: a physical hit")
  use(EMBER, { guard = A.WEAK_ARMOR }, highest)
  check(stage(E.them, "defense") == 0 and stage(E.them, "speed") == 0, "WEAK_ARMOR: not a special one")
end

local function checkAngerPoint()
  local roll = E.Rules.crit.roll
  E.Rules.crit.roll = function() return true end
  use(TACKLE, { guard = A.ANGER_POINT })
  check(stage(E.them, "attack") == 6 and heard("ANGER POINT"), "ANGER_POINT: a critical hit")
  E.them.substituteHP = 500
  reset({ guard = A.ANGER_POINT })
  E.Engine.resolveMove(E.me, E.them, TACKLE, 1, E.ad, E.st, {})
  check(stage(E.them, "attack") == 0, "ANGER_POINT: not on its Substitute")
  E.them.substituteHP = nil
  E.Rules.crit.roll = function() return false end
  use(TACKLE, { guard = A.ANGER_POINT })
  check(stage(E.them, "attack") == 0, "ANGER_POINT: not an ordinary hit")
  E.Rules.crit.roll = roll
end

local function checkContact()
  use(TACKLE, { ability = A.POISON_TOUCH, theirs = PSYCHIC }, lowest)
  check(E.ad:status(E.them) == "PSN", "POISON_TOUCH poisons")
  use(TACKLE, { ability = A.POISON_TOUCH, theirs = PSYCHIC }, highest)
  check(not E.ad:status(E.them), "three times in ten")
  use(SURF, { ability = A.POISON_TOUCH, theirs = PSYCHIC }, lowest)
  check(not E.ad:status(E.them), "and only by contact")
  use(TACKLE, { ability = A.POISON_TOUCH, theirs = PSYCHIC, guard = A.SYNCHRONIZE }, lowest)
  check(E.ad:status(E.me) == "PSN", "which Synchronize gives back")
  use(TACKLE, { by = true, ability = A.PICKPOCKET, theirItem = SITRUS })
  check(E.me.item == SITRUS and E.them.item == 0, "PICKPOCKET takes the item")
  use(SURF, { by = true, ability = A.PICKPOCKET, theirItem = SITRUS })
  check(E.them.item == SITRUS, "PICKPOCKET: only by contact")
  use(TACKLE, { by = true, ability = A.PICKPOCKET, theirItem = SITRUS, item = 200 })
  check(E.them.item == SITRUS and E.me.item == 200, "PICKPOCKET: not with its own")
  E.State.partyMon(E.me).item = nil
end

local function checkCursedBody()
  E.me.mon.moves[1], E.me.mon.pp[1] = TACKLE, 30
  use(TACKLE, { guard = A.CURSED_BODY }, lowest)
  check(E.me.expDisabledMove == TACKLE and heard("STRINGID_PKMNMOVEWASDISABLED"), "CURSED_BODY disables the move")
  E.Engine.resolveMove(E.me, E.them, TACKLE, 1, E.ad, E.st, {})
  check(heard("STRINGID_PKMNMOVEISDISABLED"), "which cannot be used then")
  use(TACKLE, { guard = A.CURSED_BODY }, highest)
  check(not E.me.expDisabledMove, "three times in ten")
end

local function checkFaints()
  local function kill(move, more)
    reset(more)
    E.them.mon.hp, E.me.stages.accuracy = 1, 6
    E.Engine.resolveMove(E.me, E.them, move, 1, E.ad, E.st, {})
    return 300 - E.me.mon.hp
  end
  check(kill(TACKLE, { guard = A.AFTERMATH }) == 75, "AFTERMATH takes a quarter")
  check(kill(SURF, { guard = A.AFTERMATH }) == 0, "AFTERMATH: only by contact")
  check(kill(TACKLE, { guard = A.AFTERMATH, ability = A.DAMP }) == 0, "AFTERMATH: Damp stops it")
  local living = E.Engine.hasLivingMons
  E.Engine.hasLivingMons = function() return true end
  kill(TACKLE, { ability = A.MOXIE })
  check(stage(E.me, "attack") == 1 and heard("MOXIE"), "MOXIE: a foe fainted")
  E.Engine.hasLivingMons = function() return false end
  kill(TACKLE, { ability = A.MOXIE })
  check(stage(E.me, "attack") == 0, "MOXIE: not after the last one")
  E.Engine.hasLivingMons = living
  use(TACKLE, { ability = A.MOXIE })
  check(stage(E.me, "attack") == 0, "MOXIE: nobody fainted")
end

local function checkSteadfast()
  reset({ ability = A.STEADFAST })
  E.me.flinched = true
  E.Engine.resolveMove(E.me, E.them, TACKLE, 1, E.ad, E.st, {})
  check(stage(E.me, "speed") == 1 and heard("STRINGID_PKMNFLINCHED"), "STEADFAST: a flinch raises Speed")
  use(TACKLE, { ability = A.STEADFAST })
  check(stage(E.me, "speed") == 0, "STEADFAST: no flinch, nothing")
end

local function checkSapSipper()
  for _, move in ipairs({ ABSORB, SPORE, LEECH_SEED }) do
    local dealt = use(move, { guard = A.SAP_SIPPER, hp = 100 }, lowest)
    check(dealt == 0 and stage(E.them, "attack") == 1 and not E.ad:status(E.them) and not E.them.expSeeded
      and E.me.mon.hp == 100, "SAP_SIPPER: move " .. move)
    check(not heard("STRINGID_PKMNEVADEDATTACK"), "and nothing else is said")
  end
  check(use(ABSORB, {}) > 0, "without it Absorb hurts")
  check(use(SURF, { guard = A.STORM_DRAIN }) == 0 and stage(E.them, "spAtk") == 1, "STORM_DRAIN: Surf")
end

local function checkLowered()
  use(GROWL, { guard = A.DEFIANT })
  check(stage(E.them, "attack") == 1 and heard("DEFIANT"), "DEFIANT: Growl ends one up")
  use(TICKLE, { guard = A.DEFIANT })
  check(stage(E.them, "attack") == 3 and stage(E.them, "defense") == -1, "DEFIANT: twice on Tickle")
  use(SUPERPOWER, { ability = A.DEFIANT })
  check(stage(E.me, "attack") == -1, "DEFIANT: not what it does to itself")
  use(LEER, { guard = A.BIG_PECKS })
  check(stage(E.them, "defense") == 0 and heard("STRINGID_PKMNSXPREVENTSYLOSS"), "BIG_PECKS: Leer does nothing")
  use(GROWL, { guard = A.BIG_PECKS })
  check(stage(E.them, "attack") == -1, "BIG_PECKS: only Defense")
  use(SUPERPOWER, { ability = A.BIG_PECKS })
  check(stage(E.me, "defense") == -1, "BIG_PECKS: not its own")
end

local function checkContrary()
  use(GROWL, { guard = A.CONTRARY })
  check(stage(E.them, "attack") == 1 and heard("STRINGID_DEFENDERSSTATROSE"), "CONTRARY: Growl raises")
  use(SAND_ATTACK, { guard = A.CONTRARY })
  check(stage(E.them, "accuracy") == 1, "CONTRARY: Sand-Attack too")
  use(SWORDS_DANCE, { ability = A.CONTRARY })
  check(stage(E.me, "attack") == -2, "CONTRARY: Swords Dance lowers")
  use(SUPERPOWER, { ability = A.CONTRARY })
  check(stage(E.me, "attack") == 1 and stage(E.me, "defense") == 1, "CONTRARY: Superpower raises")
  use(SWAGGER, { guard = A.CONTRARY })
  check(stage(E.them, "attack") == -2 and E.them.confusionTurns, "CONTRARY: Swagger lowers, and confuses")
end

local function checkIntimidate()
  local function meet(guard)
    reset({ ability = A.INTIMIDATE, guard = guard })
    E.me.expIntimidated, E.me.expIntimidatePending = true, true
    E.Abilities.runIntimidate(E.ad)
    return stage(E.them, "attack"), stage(E.them, "speed")
  end
  check(meet() == -1, "INTIMIDATE as always")
  check(meet(A.DEFIANT) == 1, "against DEFIANT")
  check(meet(A.CONTRARY) == 1, "against CONTRARY")
  local attack, speed = meet(A.RATTLED)
  check(attack == -1 and speed == 1, "against RATTLED")
end

return K.driver({ checkTypes, checkWeakArmor, checkAngerPoint, checkContact, checkCursedBody, checkFaints,
  checkSteadfast, checkSapSipper, checkLowered, checkContrary, checkIntimidate })
