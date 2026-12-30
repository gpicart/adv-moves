-- Driver: the hidden abilities of coming in and leaving, and the ones that
-- bend a rule, in a real Gen 3 battle (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/ability_rules.lua
-- With the ability and without it.  Prints PASS/FAIL lines.
local K = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_items/tests/drivers/ability_kit.lua")
local E, A, check, near, reset, use, heard, lowest = K.E, K.A, K.check, K.near, K.reset, K.use, K.heard, K.lowest

local FIRE, PSYCHIC, ELECTRIC = 10, 14, 13
local TACKLE, GROWL, EMBER, THUNDER_WAVE, SPIKES, ROAR = 33, 45, 52, 86, 191, 46
local DOUBLE_EDGE, JUMP_KICK, STRUGGLE, THUNDERBOLT, GUILLOTINE, WRAP = 38, 26, 165, 85, 12, 35
local SITRUS, LIECHI, LEFTOVERS = 142, 168, 200

local function comeIn(ability, more)
  more = more or {}
  more.ability = A[ability]
  reset(more)
  if more.moves then for slot = 1, 4 do E.them.mon.moves[slot] = more.moves[slot] end end
  return E.Engine.switchInEffects(E.st, E.ad, E.me, { spikes = true })
end

local function checkEntry()
  comeIn("FRISK", { theirItem = SITRUS })
  check(heard("frisked"), "FRISK says the item")
  check(not comeIn("FRISK") and #E.said == 0, "FRISK: nothing to find")
  comeIn("ANTICIPATION", { mine = FIRE, moves = { TACKLE, 57 } })
  check(heard("shuddered"), "ANTICIPATION: Surf on a Fire type")
  comeIn("ANTICIPATION", { mine = FIRE, moves = { TACKLE, GUILLOTINE } })
  check(heard("shuddered"), "ANTICIPATION: Guillotine")
  comeIn("ANTICIPATION", { mine = FIRE, moves = { TACKLE, EMBER } })
  check(#E.said == 0, "ANTICIPATION: nothing to fear")
  comeIn("UNNERVE")
  check(heard("UNNERVE"), "UNNERVE says so")
end

local function checkImposter()
  E.them.mon.moves[1] = TACKLE
  comeIn("IMPOSTER", { guard = A.INTIMIDATE, theirs = PSYCHIC })
  check(E.me.transformed and E.me.expTransform.species == E.them.species, "IMPOSTER turns into the foe")
  check(E.me.ability == A.INTIMIDATE and heard("STRINGID_PKMNTRANSFORMEDINTO"), "with its ability")
  check(E.them.stages.attack == -1, "which acts at once")
  check(E.State.partyMon(E.me).ability ~= 1000 + 58, "and the party's own Pokemon is as it was")
end

local function checkRegenerator()
  reset({ ability = A.REGENERATOR, hp = 100 })
  E.me.advRested = nil
  E.Engine.switchOutEffects(E.st, E.ad, E.me)
  E.Engine.switchOutEffects(E.st, E.ad, E.me)
  check(E.me.mon.hp == 200, "REGENERATOR heals a third, once")
  reset({ hp = 100 })
  E.Engine.switchOutEffects(E.st, E.ad, E.me)
  check(E.me.mon.hp == 100, "nobody else does")
end

local function checkBerries()
  local Held = require("src.core.game3.battle.held_items")
  local function eats(item, hp, ability, guard)
    reset({ item = item, hp = hp, ability = A[ability], guard = A[guard] })
    Held.normal(E.ad, E.me, false)
    return E.me.item == 0
  end
  check(eats(SITRUS, 100), "a Berry is eaten")
  check(not eats(SITRUS, 100, nil, "UNNERVE"), "not in front of UNNERVE")
  check(eats(LIECHI, 75) and not eats(LIECHI, 150), "Liechi at a quarter")
  check(eats(LIECHI, 150, "GLUTTONY"), "at half with GLUTTONY")
  reset({ item = LEFTOVERS, hp = 100, guard = A.UNNERVE })
  Held.normal(E.ad, E.me, false)
  check(E.me.mon.hp > 100, "UNNERVE: Leftovers are no Berry")
  local plain = use(THUNDERBOLT, { theirItem = E.items.WACAN_BERRY })
  check(E.them.item == 0, "Wacan Berry weakens Thunderbolt")
  check(use(THUNDERBOLT, { theirItem = E.items.WACAN_BERRY, ability = A.UNNERVE }) > plain * 1.5
    and E.them.item ~= 0, "not in front of UNNERVE")
end

local function hit(more, stages)
  reset(more)
  for who, list in pairs(stages or {}) do for stat, n in pairs(list) do E[who].stages[stat] = n end end
  return (E.Damage.calc(E.me, E.them, E.Moves.get(TACKLE), { forceCrit = false, noRandom = true, adapter = E.ad,
    st = E.st }))
end

local function checkUnaware()
  local plain = hit({})
  check(hit({}, { me = { attack = 6 } }) > plain * 3, "a raised Attack counts")
  near(hit({ guard = A.UNAWARE }, { me = { attack = 6 } }), plain, "UNAWARE does not see it")
  near(hit({ ability = A.UNAWARE }, { them = { defense = 6 } }), plain, "nor a raised Defense")
  check(hit({ ability = A.UNAWARE }, { me = { attack = 6 } }) > plain * 3, "its own counts")
  check(E.me.stages.attack == 6, "and the stages are as they were")
  local function aim(ability)
    reset({ ability = A[ability] })
    E.them.stages.evasion = 6
    local seen
    local remove = require("src.mods.Runtime").hooks:wrap("battle.accuracy", function(next, c)
      seen = c.accuracy
      return next(c)
    end, -10)
    E.Engine.resolveMove(E.me, E.them, TACKLE, 1, E.ad, E.st, {})
    remove()
    return seen
  end
  check(aim() < 40 and aim("UNAWARE") >= 90, "nor how hard it is to hit")
end

local function checkInfiltrator()
  local side = E.ad:ownSide(E.them)
  local function through(ability, move, dice)
    reset({ ability = A[ability] })
    E.them.substituteHP, E.me.stages.accuracy = 200, 6
    side.expReflectTurns, side.expSafeguardTurns, side.expMistTurns = 5, 5, 5
    local before, roll = E.them.mon.hp, E.ad.roll
    if dice then E.ad.roll = function(_, low, high) return dice(low, high) end end
    E.Engine.resolveMove(E.me, E.them, move, 1, E.ad, E.st, {})
    E.ad.roll = roll
    return before - E.them.mon.hp
  end
  check(through(nil, TACKLE) == 0, "a Substitute takes the hit")
  check(through("INFILTRATOR", TACKLE) > 0 and E.them.substituteHP == 200, "INFILTRATOR goes round it")
  through("INFILTRATOR", THUNDER_WAVE, lowest)
  check(E.ad:status(E.them) == "PAR", "and round Safeguard")
  through("INFILTRATOR", GROWL)
  check(E.them.stages.attack == -1, "and round Mist")
  check(side.expReflectTurns == 5 and side.expMistTurns == 5 and side.expSafeguardTurns == 5, "which all stay up")
  through("INFILTRATOR", 280)
  check(not side.expReflectTurns, "Brick Break still breaks Reflect")
  side.expReflectTurns, side.expSafeguardTurns, side.expMistTurns = nil, nil, nil
end

local function checkProtean()
  use(EMBER, { ability = A.PROTEAN })
  check(E.me.type1 == FIRE and not E.me.type2 and heard("STRINGID_PKMNCHANGEDTYPEWITH"), "PROTEAN: Ember, Fire")
  E.Engine.resolveMove(E.me, E.them, THUNDERBOLT, 1, E.ad, E.st, {})
  check(E.me.type1 == FIRE, "once until it leaves")
  use(THUNDER_WAVE, { ability = A.PROTEAN })
  check(E.me.type1 == ELECTRIC, "PROTEAN: a status move too")
  use(EMBER)
  check(E.me.type1 == 0, "nobody else changes")
end

local function checkBounce()
  use(GROWL, { guard = A.MAGIC_BOUNCE })
  check(E.me.stages.attack == -1 and E.them.stages.attack == 0 and heard("MAGIC BOUNCE"), "MAGIC_BOUNCE: Growl")
  use(THUNDER_WAVE, { guard = A.MAGIC_BOUNCE, both = true }, lowest)
  check(E.ad:status(E.me) == "PAR" and not E.ad:status(E.them), "MAGIC_BOUNCE: Thunder Wave")
  local mine, theirs = E.ad:ownSide(E.me), E.ad:ownSide(E.them)
  use(SPIKES, { guard = A.MAGIC_BOUNCE })
  check((mine.spikes or 0) == 1 and (theirs.spikes or 0) == 0, "MAGIC_BOUNCE: Spikes")
  check(use(TACKLE, { guard = A.MAGIC_BOUNCE }) > 0, "MAGIC_BOUNCE: an attack hits")
  use(GROWL, { guard = A.MAGIC_BOUNCE, ability = A.MAGIC_BOUNCE })
  check(E.me.stages.attack + E.them.stages.attack == -1, "MAGIC_BOUNCE: only once between two")
  check(E.Moves.get(ROAR) ~= nil and not E.them.expMagicCoat, "and it is not left waiting")
end

local function checkGuardTurn()
  local function turn(ability, set)
    reset({ ability = A[ability], status = set.status, weather = set.weather })
    for key, value in pairs(set) do if key ~= "status" and key ~= "weather" then E.me[key] = value end end
    require("src.core.game3.battle.residuals").collectEvents(E.ad)
    return E.me.mon.hp
  end
  local sets = { poison = { status = "PSN" }, burn = { status = "BRN" }, sand = { weather = "SAND" },
    hail = { weather = "HAIL" }, curse = { expCursed = true }, seed = { expSeeded = true, expSeedSource = E.them },
    wrap = { expTrapTurns = 3, expTrapMove = WRAP, expTrapSource = E.them } }
  for name, set in pairs(sets) do
    check(turn(nil, set) < 300, name .. " hurts")
    check(turn("MAGIC_GUARD", set) == 300, "but not MAGIC_GUARD")
    if set.expTrapTurns then check(E.me.expTrapTurns == 2, "and Wrap's turns go by") end
    if set.expSeeded then check(E.me.expSeeded, "and the seed is still there") end
  end
  E.me.expTrapSource, E.me.expTrapMove, E.me.expSeedSource = nil, nil, nil
end

local function checkGuardMoves()
  local function lost(ability, move, guard, item)
    use(move, { ability = A[ability], guard = A[guard], theirItem = item })
    return 300 - E.me.mon.hp
  end
  check(lost(nil, DOUBLE_EDGE) > 0 and lost("MAGIC_GUARD", DOUBLE_EDGE) == 0, "MAGIC_GUARD: no recoil")
  check(lost("MAGIC_GUARD", STRUGGLE) > 0, "but Struggle's")
  check(lost(nil, TACKLE, "ROUGH_SKIN") > 0 and lost("MAGIC_GUARD", TACKLE, "ROUGH_SKIN") == 0, "nor Rough Skin")
  check(lost("MAGIC_GUARD", TACKLE, nil, E.items.ROCKY_HELMET) == 0, "nor Rocky Helmet")
  reset({ ability = A.MAGIC_GUARD, item = E.items.LIFE_ORB })
  E.me.stages.accuracy = 6
  E.Engine.resolveMove(E.me, E.them, TACKLE, 1, E.ad, E.st, {})
  check(E.me.mon.hp == 300, "nor Life Orb")
  local function crash(ability)
    for _ = 1, 50 do  -- until it misses
      reset({ ability = A[ability] })
      E.me.stages.accuracy, E.them.stages.evasion = -6, 6
      E.Engine.resolveMove(E.me, E.them, JUMP_KICK, 1, E.ad, E.st, {})
      if heard("STRINGID_PKMNCRASHED") then return 300 - E.me.mon.hp end
    end
  end
  local hurt, spared = crash(), crash("MAGIC_GUARD")
  check(hurt > 0 and spared == 0, ("nor a crash (%d, %d)"):format(hurt, spared))
  comeIn("MAGIC_GUARD")
  check(E.me.mon.hp == 300, "nor Spikes")
  comeIn()
  check(E.me.mon.hp < 300, "which hurt anybody else")
  use(TACKLE, { by = true, ability = A.MAGIC_GUARD })
  check(E.me.mon.hp < 300, "an attack hurts it")
end

return K.driver({ checkEntry, checkRegenerator, checkBerries, checkUnaware, checkInfiltrator, checkProtean,
  checkBounce, checkGuardTurn, checkGuardMoves, checkImposter })
