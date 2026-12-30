-- Driver: the hidden abilities of Speed, accuracy, weather and the end of the
-- turn in a real Gen 3 battle (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/ability_turns.lua
-- Each one through the engine's own order, moves and end of turn, with it and
-- without it.  Prints PASS/FAIL lines.
local K = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_items/tests/drivers/ability_kit.lua")
local E, A, check, near, reset, use, heard, lowest = K.E, K.A, K.check, K.near, K.reset, K.use, K.heard, K.lowest

local DARK = 17
local TACKLE, GROWL, QUICK_ATTACK, SURF, EMBER, THUNDER_WAVE = 33, 45, 98, 57, 52, 86
local SLEEP_POWDER, TOXIC, REST, BODY_SLAM, SPIKES = 79, 92, 156, 34, 191
local SITRUS, OCCA = 142, 723

local function speed(ability, more)
  reset(more)
  E.me.ability, E.me.mon.speed = A[ability] or K.PLAIN, 100
  return E.Engine.speedOf(E.me, E.st, E.ad)
end

local function checkSpeed()
  local plain = speed()
  near(speed("QUICK_FEET", { status = "BRN" }), plain * 1.5, "QUICK_FEET, burned")
  near(speed("QUICK_FEET", { status = "PAR" }), plain * 1.5, "QUICK_FEET, paralysed")
  near(speed("QUICK_FEET"), plain, "QUICK_FEET, healthy")
  near(speed("SAND_RUSH", { weather = "SAND" }), plain * 2, "SAND_RUSH in a sandstorm")
  near(speed("SAND_RUSH"), plain, "SAND_RUSH in no storm")
  near(speed("UNBURDEN"), plain, "UNBURDEN, never had an item")
  near(speed("UNBURDEN", { item = SITRUS }), plain, "UNBURDEN, still with it")
  near(speed("UNBURDEN"), plain * 2, "UNBURDEN, once it is gone")
  check(E.me.mon.speed == 100, "and the stat itself is as it was")
  E.me.advHadItem = nil
end

-- Whether my move goes before theirs: I am the slower one.
local function first(ability, mine, theirs)
  reset({ ability = A[ability] })
  E.me.mon.speed, E.them.mon.speed = 50, 100
  local plan = E.Engine.planTurnFromActions(E.st, E.ad,
    { kind = "move", move = mine, slot = 1 }, { kind = "move", move = theirs, slot = 1 })
  return plan[1].user == E.me
end

local function checkPrankster()
  check(not first(nil, GROWL, TACKLE), "the slower one goes last")
  check(first("PRANKSTER", GROWL, TACKLE), "PRANKSTER: Growl goes first")
  check(not first("PRANKSTER", TACKLE, TACKLE), "PRANKSTER: Tackle does not")
  check(not first("PRANKSTER", GROWL, QUICK_ATTACK), "PRANKSTER: as soon as Quick Attack, so by Speed")
  E.st.advTrickRoom = 3
  check(first("PRANKSTER", GROWL, QUICK_ATTACK), "which Trick Room turns round")
  check(first("PRANKSTER", GROWL, TACKLE), "PRANKSTER: first in Trick Room too")
  E.st.advTrickRoom = nil
  use(GROWL, { ability = A.PRANKSTER, theirs = DARK })
  check((E.them.stages.attack or 0) == 0 and heard("STRINGID_ITDOESNTAFFECT"), "PRANKSTER: not on a Dark type")
  use(GROWL, { ability = A.PRANKSTER })
  check(E.them.stages.attack == -1, "PRANKSTER: on any other")
  use(SPIKES, { ability = A.PRANKSTER, theirs = DARK })
  check(not heard("STRINGID_ITDOESNTAFFECT"), "PRANKSTER: Spikes go on the field")
  use(GROWL, { theirs = DARK })
  check(E.them.stages.attack == -1, "a Dark type feels anybody else's")
end

local function checkAim()
  local seen
  local remove = require("src.mods.Runtime").hooks:wrap("battle.accuracy", function(next, c)
    seen = c.accuracy
    return next(c)
  end, -10)
  local function aim(move, more, confused)
    more.aim, seen = false, nil
    local clear = E.ad.clearStatus
    E.ad.clearStatus = function(...) if confused then E.them.confusionTurns = 3 end return clear(...) end
    K.reset(more)
    E.ad.clearStatus = clear
    if confused then E.them.confusionTurns = 3 end
    E.Engine.resolveMove(E.me, E.them, move, 1, E.ad, E.st, {})
    return seen
  end
  local plain = aim(TACKLE, {})
  near(aim(TACKLE, { guard = A.TANGLED_FEET }, true), plain / 2, "TANGLED_FEET, confused")
  near(aim(TACKLE, { guard = A.TANGLED_FEET }), plain, "TANGLED_FEET, not confused")
  near(aim(TACKLE, { guard = A.SNOW_CLOAK, weather = "HAIL" }), plain * 0.8, "SNOW_CLOAK in hail")
  near(aim(TACKLE, { guard = A.SNOW_CLOAK }), plain, "SNOW_CLOAK in no hail")
  check(aim(TOXIC, { guard = A.WONDER_SKIN }) == 50, "WONDER_SKIN: Toxic hits half the time")
  check(aim(TOXIC, {}) > 50, "without it, as always")
  near(aim(TACKLE, { guard = A.WONDER_SKIN }), plain, "WONDER_SKIN: an attack, as always")
  remove()
end

local function checkBlocks()
  use(SLEEP_POWDER, { guard = A.OVERCOAT }, lowest)
  check(not E.ad:status(E.them) and heard("STRINGID_PKMNSXBLOCKSY"), "OVERCOAT stops Sleep Powder")
  use(THUNDER_WAVE, { guard = A.OVERCOAT }, lowest)
  check(E.ad:status(E.them) == "PAR", "OVERCOAT does not stop Thunder Wave")
  use(THUNDER_WAVE, { guard = A.LEAF_GUARD, weather = "SUN" }, lowest)
  check(not E.ad:status(E.them) and heard("STRINGID_PKMNSXBLOCKSY"), "LEAF_GUARD in sun stops Thunder Wave")
  local dealt = use(BODY_SLAM, { guard = A.LEAF_GUARD, weather = "SUN" }, lowest)
  check(dealt > 0 and not E.ad:status(E.them), "LEAF_GUARD in sun: Body Slam hits and does not paralyse")
  use(BODY_SLAM, { guard = A.LEAF_GUARD }, lowest)
  check(E.ad:status(E.them) == "PAR", "LEAF_GUARD without sun: it does")
  use(REST, { ability = A.LEAF_GUARD, weather = "SUN", hp = 100 })
  check(not E.ad:status(E.me) and E.me.mon.hp == 100, "LEAF_GUARD in sun cannot Rest")
end

local function checkDrySkin()
  reset()
  local function surf(guard, hp)
    local full = E.them.mon.maxHp
    K.reset({ guard = guard })
    E.them.mon.hp, E.me.stages.accuracy = hp, 6
    E.Engine.resolveMove(E.me, E.them, SURF, 1, E.ad, E.st, {})
    return E.them.mon.hp - hp, full
  end
  near((surf(A.DRY_SKIN, 500)), 999 / 4, "DRY_SKIN drinks Surf")
  check(surf(A.DRY_SKIN, 999) == 0 and heard("STRINGID_PKMNSXMADEYUSELESS"), "DRY_SKIN at full HP")
  check(surf(nil, 500) < 0, "Surf hurts anybody else")
end

local function hit(move, more)
  reset(more)
  return (E.Damage.calc(E.me, E.them, E.Moves.get(move), { forceCrit = false, noRandom = true,
    adapter = E.ad, st = E.st, weather = E.st.weather }))
end

local function checkDamage()
  local plain = hit(EMBER, { theirs = 0 })
  near(hit(EMBER, { theirs = 0, guard = A.DRY_SKIN }), plain * 1.25, "DRY_SKIN and fire")
  plain = hit(EMBER, { weather = "SUN" })
  near(hit(EMBER, { weather = "SUN", ability = A.SOLAR_POWER }), plain * 1.5, "SOLAR_POWER, a special move")
  plain = hit(TACKLE, { weather = "SUN" })
  near(hit(TACKLE, { weather = "SUN", ability = A.SOLAR_POWER }), plain, "SOLAR_POWER, a physical one")
end

-- My HP out of 300, from 150, after the ability's own step.
local function turn(ability, more, dice)
  more = more or {}
  more.ability, more.hp = A[ability], more.hp or 150
  reset(more)
  E.me.expUsedHeldItem = more.used
  local roll = E.ad.roll
  if dice then E.ad.roll = function(_, low, high) return dice(low, high) end end
  E.Abilities.endTurn(E.ad, E.me)
  E.ad.roll = roll
  return E.me.mon.hp
end

local function checkTurnEnd()
  check(turn("SOLAR_POWER", { weather = "SUN" }) == 113, "SOLAR_POWER costs an eighth in sun")
  check(turn("SOLAR_POWER") == 150, "and nothing without it")
  check(turn("ICE_BODY", { weather = "HAIL" }) == 168, "ICE_BODY heals a sixteenth in hail")
  check(turn("DRY_SKIN", { weather = "RAIN" }) == 187, "DRY_SKIN heals an eighth in rain")
  check(turn("DRY_SKIN", { weather = "SUN" }) == 113, "and loses it in sun")
  turn("HYDRATION", { weather = "RAIN", status = "TOX" })
  check(not E.ad:status(E.me) and heard("STRINGID_PKMNSXCUREDYPROBLEM"), "HYDRATION cures in rain")
  turn("HYDRATION", { status = "TOX" })
  check(E.ad:status(E.me) == "TOX", "and not without it")
  turn("MOODY", {}, lowest)
  check(E.me.stages.attack == 2 and E.me.stages.defense == -1, "MOODY: one up two, another down one")
  turn("MOODY", {}, function(_, high) return high end)
  check(E.me.stages.spDef == 2 and E.me.stages.spAtk == -1, "MOODY: by the dice")
end

local function checkHarvest()
  turn("HARVEST", { used = SITRUS, weather = "SUN" }, function(_, high) return high end)
  check(E.me.item == SITRUS and heard("harvested"), "HARVEST: always in sun")
  turn("HARVEST", { used = SITRUS }, lowest)
  check(E.me.item == SITRUS, "HARVEST: half the time without it")
  turn("HARVEST", { used = SITRUS }, function(_, high) return high end)
  check(E.me.item == 0, "and the other half not")
  turn("HARVEST", { used = OCCA, weather = "SUN" })
  check(E.me.item == OCCA, "HARVEST: one of the Berries of this mod")
  turn("HARVEST", { used = E.items.FOCUS_SASH, weather = "SUN" })
  check(E.me.item == 0, "HARVEST: only a Berry")
  E.State.partyMon(E.me).item = nil
end

local function checkHail()
  local function left(ability)
    reset({ ability = A[ability], weather = "HAIL" })
    E.Residuals.tickWeather(E.ad)
    return E.me.mon.hp
  end
  check(left() < 300, "hail hurts")
  for _, ability in ipairs({ "SNOW_CLOAK", "ICE_BODY", "OVERCOAT" }) do
    check(left(ability) == 300, "but not " .. ability)
  end
  reset({ ability = A.OVERCOAT, weather = "SAND" })
  E.Residuals.tickWeather(E.ad)
  check(E.me.mon.hp == 300, "nor a sandstorm OVERCOAT")
  E.st.weather = nil
end

return K.driver({ checkSpeed, checkPrankster, checkAim, checkBlocks, checkDrySkin, checkDamage, checkTurnEnd,
  checkHarvest, checkHail })
