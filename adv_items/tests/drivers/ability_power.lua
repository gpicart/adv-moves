-- Driver: the hidden abilities of damage and critical hits in a real Gen 3
-- battle (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/ability_power.lua
-- Each one through the engine's own formula, moves, texts and end of turn,
-- against the same hit without it.  Prints PASS/FAIL lines.  Rounding: the
-- engine drops fractions at several steps, so a hit may land 3 off.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local fails, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end
local function near(got, want, msg)
  check(math.abs(got - want) <= 3, ("%s: %s, expected %s"):format(msg, got, want))
end

local NORMAL, POISON, ROCK, GHOST, WATER, PSYCHIC = 0, 3, 5, 7, 11, 14
local COMET_PUNCH, ICE_PUNCH, STOMP, TAKE_DOWN, WATER_GUN, SURF, LOW_KICK = 4, 8, 23, 36, 55, 57, 67
local ROCK_THROW, SLUDGE_BOMB, METAL_CLAW, BODY_SLAM, STRUGGLE, SLASH = 88, 188, 232, 34, 165, 163
local PLAIN = 51  -- KEEN_EYE, which does nothing to a hit
local E, A = {}, {}

local function startBattle(game)
  require("src.core.game3.party").giveMon(assert(require("src.core.game3.runtime").getSession()), 150, 70)
  local Trainers, foe = require("src.core.game3.scripting.trainers"), nil
  for id = 1, 50 do
    foe = Trainers.foeFromId(id)
    if foe and foe.party and #foe.party > 0 then break end
  end
  E.Bridge = require("src.core.game3.battle_bridge")
  assert(E.Bridge.start(nil, game, foe, { headless = true, autoFight = false, fade = false }))
  local Battle = require("src.core.game3.battle")
  E.Damage, E.Engine = require("src.core.game3.battle.damage"), require("src.core.game3.battle.engine")
  E.Moves, E.Rules = require("src.core.game3.battle.moves"), require("src.core.game3.battle.rules")
  E.Abilities = require("src.core.game3.battle.abilities")
  E.st, E.ad = Battle.getState(), Battle._adapter
  E.me, E.them = E.st.player, E.st.enemy
  for number, key in pairs(require("src.core.game3.battle.adapter").ABILITY_BY_ID) do A[key] = number end
  local say = E.ad.sayText
  E.ad.sayText = function(self, id, ...) E.said[#E.said + 1] = id return say(self, id, ...) end
  E.said = {}
end

-- Both sides as new: mine Normal, theirs Water, nobody with an ability that
-- counts.  `more` changes what a check needs.
local function reset(more)
  more = more or {}
  local a, d = E.me.mon, E.them.mon
  a.attack, a.spAtk, a.maxHp, a.hp = 300, 300, 300, 300
  d.defense, d.spDef, d.maxHp, d.hp = 200, 200, 999, more.full and 999 or 998
  E.me.type1, E.me.type2 = more.mine or NORMAL, more.mine or NORMAL
  E.them.type1, E.them.type2 = more.theirs or WATER, more.theirs or WATER
  E.me.ability, E.them.ability = more.ability or PLAIN, more.guard or PLAIN
  E.me.item, E.them.item, E.me.stages, E.them.stages = more.item or 0, 0, {}, {}
  E.ad:clearStatus(E.me)
  E.ad:clearStatus(E.them)
  E.me.status, E.me.mon.status = more.status, more.status
  E.them.flinched, E.said, E.st.weather = nil, {}, more.weather
  E.me.expMovedThisTurn, E.them.expMovedThisTurn = nil, nil
end

local function hit(move, more)
  reset(more)
  more = more or {}
  return E.Damage.calc(E.me, E.them, E.Moves.get(move), { forceCrit = more.crit or false, noRandom = true,
    rng = function() return 100 end, adapter = not more.ai and E.ad or nil, st = E.st, weather = more.weather })
end

-- The same hit with the ability, against `times` the one without it.
local function times(ability, move, factor, msg, more)
  more = more or {}
  more.ability = nil
  local plain = hit(move, more)
  more.ability = A[ability]
  near(hit(move, more), plain * factor, ("%s, %s"):format(ability, msg))
end

local function checkPower()
  times("SHEER_FORCE", STOMP, 1.3, "Stomp")
  times("SHEER_FORCE", STOMP, 1.3, "Stomp, as the AI works it out", { ai = true })
  times("SHEER_FORCE", SLASH, 1, "Slash, which adds nothing")
  times("TECHNICIAN", WATER_GUN, 1.5, "Water Gun, 40")
  times("TECHNICIAN", SURF, 1, "Surf, 95")
  times("RECKLESS", TAKE_DOWN, 1.2, "Take Down")
  times("RECKLESS", STRUGGLE, 1, "Struggle")
  times("IRON_FIST", ICE_PUNCH, 1.2, "Ice Punch")
  times("IRON_FIST", BODY_SLAM, 1, "Body Slam")
  times("SAND_FORCE", ROCK_THROW, 1.3, "Rock Throw in a sandstorm", { weather = "SAND" })
  times("SAND_FORCE", ROCK_THROW, 1, "Rock Throw in no storm")
  local special = E.split and SLUDGE_BOMB or SURF
  times("TOXIC_BOOST", BODY_SLAM, 1.5, "Body Slam, badly poisoned", { status = "TOX" })
  times("TOXIC_BOOST", BODY_SLAM, 1, "Body Slam, healthy")
  if not E.split then times("TOXIC_BOOST", special, 1, "Surf, poisoned", { status = "PSN" }) end
end

local function checkRivalry()
  local mine, theirs = E.me.mon, E.them.mon
  local before, after = mine.gender, theirs.gender
  mine.gender, theirs.gender = "M", "M"
  times("RIVALRY", BODY_SLAM, 1.25, "its own gender")
  theirs.gender = "F"
  times("RIVALRY", BODY_SLAM, 0.75, "the other")
  theirs.gender = "U"
  times("RIVALRY", BODY_SLAM, 1, "a foe with none")
  mine.gender, theirs.gender = before, after
end

local function checkDamage()
  times("ADAPTABILITY", BODY_SLAM, 4 / 3, "its own type")
  times("ADAPTABILITY", SURF, 1, "another type")
  times("SNIPER", BODY_SLAM, 1.5, "a critical hit", { crit = true })
  times("SNIPER", BODY_SLAM, 1, "no critical hit")
  times("TINTED_LENS", SURF, 2, "Water on Water")
  times("TINTED_LENS", BODY_SLAM, 1, "a neutral hit")
  local plain = hit(BODY_SLAM, { full = true })
  near(hit(BODY_SLAM, { full = true, guard = A.MULTISCALE }), plain / 2, "MULTISCALE at full HP")
  near(hit(BODY_SLAM, { guard = A.MULTISCALE }), plain, "MULTISCALE with 1 HP less")
end

local function checkAnalytic()
  local before = E.st.turnActions
  E.st.turnActions = { { battler = 0, kind = "move" }, { battler = 1, kind = "move" } }
  times("ANALYTIC", BODY_SLAM, 1, "the foe still has to move")
  E.st.turnActions[2].finished = true
  times("ANALYTIC", BODY_SLAM, 1.3, "the foe has moved")
  E.st.turnActions = before
end

local function checkNumbers()
  reset({ ability = A.SUPER_LUCK })
  check(E.Rules.crit.stage(E.me, E.Moves.get(BODY_SLAM)) == 1, "SUPER_LUCK, one step")
  check(E.Rules.crit.stage(E.me, E.Moves.get(SLASH)) == 2, "SUPER_LUCK, two with Slash")
  local species = E.them.species
  E.them.species = 212  -- Scizor: 118 kg, 100 of power
  local function power(guard)
    local _, info = hit(LOW_KICK, { guard = guard })
    return info.power
  end
  check(power() == 100, "Low Kick on 118 kg: " .. power())
  check(power(A.LIGHT_METAL) == 80, "LIGHT_METAL: " .. power(A.LIGHT_METAL))
  check(power(A.HEAVY_METAL) == 120, "HEAVY_METAL: " .. power(A.HEAVY_METAL))
  E.them.species = species
end

-- A whole move, which does not miss.  `dice` answers the engine's rolls; nil leaves them alone.
local function use(move, more, dice)
  reset(more)
  E.me.stages.accuracy = 6
  local roll, before = E.ad.roll, E.them.mon.hp
  if dice then E.ad.roll = function(_, low) return dice(low) end end
  E.Engine.resolveMove(E.me, E.them, move, 1, E.ad, E.st, {})
  E.ad.roll = roll
  if os.getenv("ADV_DEBUG") then print("DEBUG", move, table.concat(E.said, " ")) end
  return before - E.them.mon.hp
end
local function lowest(low) return low end
local function heard(id)
  for _, said in ipairs(E.said) do if said == id then return true end end
  return false
end

local function checkSheerForce()
  use(SLUDGE_BOMB, { theirs = NORMAL }, lowest)
  check(E.ad:status(E.them) == "PSN", "Sludge Bomb poisons at the lowest roll")
  local dealt = use(SLUDGE_BOMB, { theirs = NORMAL, ability = A.SHEER_FORCE }, lowest)
  check(dealt > 0 and not E.ad:status(E.them), "and never with SHEER_FORCE")
  use(METAL_CLAW, { theirs = NORMAL, ability = A.SHEER_FORCE }, lowest)
  check((E.me.stages.attack or 0) == 0, "nor does Metal Claw raise its Attack")
  use(TAKE_DOWN, { theirs = NORMAL, ability = A.SHEER_FORCE }, lowest)
  check(E.me.mon.hp < 300, "Take Down still hurts it")
  local ORB = E.items.LIFE_ORB
  use(SLUDGE_BOMB, { theirs = NORMAL, item = ORB }, lowest)
  check(E.me.mon.hp == 270, "Life Orb costs a tenth")
  use(SLUDGE_BOMB, { theirs = NORMAL, item = ORB, ability = A.SHEER_FORCE }, lowest)
  check(E.me.mon.hp == 300, "but not for a move of SHEER_FORCE's")
end

local function checkHits()
  use(COMET_PUNCH, { theirs = NORMAL }, lowest)
  check(E.hits() == 2, "Comet Punch at the lowest roll: " .. E.hits())
  use(COMET_PUNCH, { theirs = NORMAL, ability = A.SKILL_LINK }, lowest)
  check(E.hits() == 5, "five with SKILL_LINK: " .. E.hits())
  check(use(BODY_SLAM, { theirs = GHOST }, lowest) == 0, "Body Slam does nothing to a Ghost")
  check(use(BODY_SLAM, { theirs = GHOST, ability = A.SCRAPPY }, lowest) > 0, "with SCRAPPY it does")
  check(not heard("STRINGID_ITDOESNTAFFECT"), "and nothing says otherwise")
  check(use(METAL_CLAW, { theirs = POISON, ability = A.SCRAPPY }, lowest) > 0, "the other types stay")
end

local function checkIntimidate()
  reset({ ability = A.SCRAPPY, guard = A.INTIMIDATE })
  E.them.expIntimidatePending = true
  E.Abilities.runIntimidate(E.ad)
  check((E.me.stages.attack or 0) == 0 and heard("STRINGID_PREVENTEDFROMWORKING"), "SCRAPPY does not feel Intimidate")
  reset({ guard = A.INTIMIDATE })
  E.them.expIntimidatePending, E.me.stages.attack = true, 0
  E.Abilities.runIntimidate(E.ad)
  check(E.me.stages.attack == -1, "another ability does")
end

local function checkStorm()
  local tick = require("src.core.game3.battle.residual_handlers").tickWeather
  local function left(ability)
    reset({ ability = ability, weather = "SAND", theirs = ROCK, mine = PSYCHIC })
    E.st.weatherTurns = 0
    tick(E.ad)
    return E.me.mon.hp
  end
  check(left() < 300, "a sandstorm hurts")
  check(left(A.SAND_FORCE) == 300, "but not SAND_FORCE")
  E.st.weather = nil
end

-- How many times the foe was hit, by the engine's own line.
local function countHits()
  local deal = require("src.core.game3.battle.effects.hit")
  local run, count = deal.dealDamage, 0
  deal.dealDamage = function(...) count = count + 1 return run(...) end
  E.hits = function() return count end
  local resolve = E.Engine.resolveMove
  E.Engine.resolveMove = function(...) count = 0 return resolve(...) end
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  local ok, err = pcall(function()
    local exports = assert(game.mods.exports.adv_items, "adv_items did not load")
    E.split, E.items = game.mods.exports.adv_split ~= nil, {}
    for _, row in ipairs(exports.Items.ROWS) do E.items[row[1]] = row[2] end
    startBattle(game)
    countHits()
    for _, step in ipairs({ checkPower, checkRivalry, checkDamage, checkAnalytic, checkNumbers, checkSheerForce,
      checkHits, checkIntimidate, checkStorm }) do step() end
    E.Bridge.finishPending("win")
  end)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
