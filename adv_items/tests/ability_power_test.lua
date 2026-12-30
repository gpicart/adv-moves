-- The hidden abilities of damage and critical hits (src/abilities/) on
-- stand-in engine modules.  The real formula and real moves are the
-- driver's job (tests/drivers/ability_power.lua).
package.path = "./?.lua;" .. package.path
local folder = "adv_items.src.abilities."
local Traits = require(folder .. "MoveTraits")
local Power = require(folder .. "PowerRules")
local Hits = require(folder .. "HitRules")
local Intimidate = require(folder .. "Intimidate")
local Guard = require(folder .. "WeatherGuard")
local Reading = require(folder .. "Reading")
local Patch = require("adv_items.src.shared.Patch")
local Ids = require("adv_movesets.src.newmoves.Ids")
local t = require("shared.tests.kit").new()
local function same(got, want, msg)
  t.check(got == want, ("%s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

local NORMAL, FIGHTING, GHOST, ROCK, WATER = 0, 1, 7, 5, 11

-- The formula stands for itself: base answers the power, and calc is base.
local function world()
  local w = { Patch = Patch, said = {}, order = {} }
  w.ability = function(battler) return battler and battler.ability end
  w.genderOf = function(battler) return battler.gender or "U" end
  w.weightOf = function() return 1000 end
  w.Damage = {
    base = function(_, _, move, opts) return opts.power or move.power end,
    lowKickPower = function(mon) return mon and mon.weight or 1000 end,
  }
  w.Damage.calc = function(a, d, move, opts) return w.Damage.base(a, d, move, opts or {}) end
  w.Rules = { crit = { stage = function(a) return a.stage or 0 end }, weather = { kind = function(k) return k end } }
  w.Types = {
    isPhysical = function(moveType) return moveType < 10 end,
    typeCalc = function(moveType, first, _, _, foresight)
      local ghost = first == GHOST and moveType <= FIGHTING and not foresight
      return nil, { immune = ghost, notVery = first == ROCK and moveType == NORMAL }
    end,
  }
  return w
end

local function hit(ability, move, more)
  local w = world()
  Power.install(w)
  more = more or {}
  local attacker = { id = 0, ability = ability, type1 = WATER, type2 = WATER, status = more.status,
    gender = more.mine }
  local defender = { id = 1, ability = more.guard, type1 = more.against or WATER, gender = more.theirs,
    mon = { hp = more.hp or 50, maxHp = 100 } }
  local opts = { crit = more.crit, weatherKind = more.weather, power = more.power, adapter = more.adapter }
  return w.Damage.base(attacker, more.itself and attacker or defender, move, opts)
end

local function move(number, effect, power, moveType)
  return { numId = number, effect = effect or 0, power = power or 100, type = moveType or NORMAL }
end

local function testTraits()
  local wanted = { DRAIN_PUNCH = "punch", BULLET_PUNCH = "punch", FLAME_CHARGE = "added", FLARE_BLITZ = "recoil" }
  for id, ask in pairs(wanted) do
    t.check(Traits[ask](move(Ids.NUMBER[id])), id .. ": " .. ask)
  end
  t.check(not Traits.punch(move(Ids.NUMBER.SUCKER_PUNCH)), "Sucker Punch is no punch")
  t.check(not Traits.recoil(move(165, 48)), "Struggle's recoil does not count")
  t.check(not Traits.added(move(168, 105)), "Thief has no added effect")
end

local function testPower()
  local plain = move(1)
  same(hit("SHEER_FORCE", move(53, 4)), 130, "Sheer Force, a burn")
  same(hit("SHEER_FORCE", plain), 100, "Sheer Force, nothing to trade")
  same(hit("TECHNICIAN", move(1, 0, 60)), 90, "Technician, 60")
  same(hit("TECHNICIAN", move(1, 0, 65)), 65, "Technician, 65")
  same(hit("TECHNICIAN", move(1, 0, 65), { power = 40 }), 60, "Technician, the power worked out")
  same(hit("RECKLESS", move(36, 48)), 120, "Reckless, Take Down")
  same(hit("RECKLESS", move(26, 45)), 120, "Reckless, a crash")
  same(hit("RECKLESS", plain), 100, "Reckless, no recoil")
  same(hit("IRON_FIST", move(8, 5)), 120, "Iron Fist, Ice Punch")
  same(hit("SAND_FORCE", move(1, 0, 100, ROCK), { weather = "SAND" }), 130, "Sand Force, Rock")
  same(hit("SAND_FORCE", move(1, 0, 100, ROCK)), 100, "Sand Force, no storm")
  same(hit("SAND_FORCE", plain, { weather = "SAND" }), 100, "Sand Force, Normal")
  same(hit("RIVALRY", plain, { mine = "M", theirs = "M" }), 125, "Rivalry, the same")
  same(hit("RIVALRY", plain, { mine = "M", theirs = "F" }), 75, "Rivalry, the other")
  same(hit("RIVALRY", plain, { mine = "M" }), 100, "Rivalry, none")
  same(hit("TOXIC_BOOST", plain, { status = "TOX" }), 150, "Toxic Boost, physical")
  same(hit("TOXIC_BOOST", move(1, 0, 100, WATER), { status = "PSN" }), 100, "Toxic Boost, special")
  same(hit("TOXIC_BOOST", plain, { status = "BRN" }), 100, "Toxic Boost, a burn")
  same(hit("SHEER_FORCE", move(53, 4), { itself = true }), 100, "never its own confusion")
end

local function testDamage()
  local plain = move(1)
  same(hit("ADAPTABILITY", move(1, 0, 99, WATER)), 132, "Adaptability, its type")
  same(hit("ADAPTABILITY", plain), 100, "Adaptability, another type")
  same(hit("ADAPTABILITY", move(165, 48, 99, WATER)), 99, "Adaptability, Struggle")
  same(hit("SNIPER", plain, { crit = true }), 150, "Sniper, a critical hit")
  same(hit("SNIPER", plain), 100, "Sniper, no critical hit")
  same(hit("TINTED_LENS", plain, { against = ROCK }), 200, "Tinted Lens, not very effective")
  same(hit("TINTED_LENS", plain), 100, "Tinted Lens, neutral")
  same(hit(nil, plain, { guard = "MULTISCALE", hp = 100 }), 50, "Multiscale, full HP")
  same(hit(nil, plain, { guard = "MULTISCALE", hp = 99 }), 100, "Multiscale, one less")
  same(hit("TINTED_LENS", plain, { against = ROCK, guard = "MULTISCALE", hp = 100 }), 100, "one on each side")
end

local function testAnalytic()
  local ad = { _st = { battlers = { [0] = {}, [1] = {}, [2] = {} } }, isFainted = function(_, b) return b.gone end }
  local function with(...)
    ad._st.turnActions = { { battler = 0, kind = "move" }, ... }
    return hit("ANALYTIC", move(1), { adapter = ad })
  end
  same(with({ battler = 1, kind = "move" }), 100, "Analytic, the foe has not moved")
  same(with({ battler = 1, kind = "move", finished = true }), 130, "Analytic, it has")
  same(with({ battler = 1, kind = "switch" }), 130, "Analytic, it switched")
  same(with({ battler = 1, kind = "move", done = true }, { battler = 2, kind = "move" }), 100, "another waits")
  ad._st.battlers[2].gone = true
  same(with({ battler = 1, kind = "move", finished = true }, { battler = 2, kind = "move" }), 130, "which fainted")
  same(hit("ANALYTIC", move(1)), 100, "Analytic, the AI's estimate")
end

local function testNumbers()
  local w = world()
  Power.install(w)
  same(w.Rules.crit.stage({ ability = "SUPER_LUCK", stage = 1 }), 2, "Super Luck, one step")
  same(w.Rules.crit.stage({ ability = "SUPER_LUCK", stage = 4 }), 4, "and not past the last")
  same(w.Damage.lowKickPower({}, { ability = "LIGHT_METAL" }), 500, "Light Metal")
  same(w.Damage.lowKickPower({}, { ability = "HEAVY_METAL" }), 2000, "Heavy Metal")
end

local function hitWorld(ability)
  local w, rolls = world(), {}
  w.Secondary = { withChance = function() return true end }
  w.ChanceRs = { finish = function(_, _, noEffect) return noEffect == true end }
  w.Hit = { run = function(M)
    if M.move.explode then error("boom") end
    local first = M.adapter:roll(0, 3)
    M.hits = first > 1 and M.adapter:roll(0, 3) % 4 + 2 or first + 2
    M.later = M.adapter:roll(0, 3)
  end }
  w.Engine = { forEachTarget = function(M, body) return body(M) end }
  Hits.install(w)
  local ad = { abilityOf = function(_, b) return b.ability end, roll = function() rolls[#rolls + 1] = 0; return 0 end }
  return w, function(row) return { adapter = ad, user = { ability = ability }, target = {}, move = row } end, ad
end

local function testSheerForce()
  local w, using = hitWorld("SHEER_FORCE")
  same(w.Secondary.withChance(using(move(53, 4))), false, "no burn")
  same(w.Secondary.withChance(using(move(36, 48))), true, "a recoil stays")
  same(w.ChanceRs.finish(using(move(53, 4)), {}, false), true, "no burn in Ruby")
  same(Hits.sheers(using(move(1))), false, "a plain move")
  w, using = hitWorld("BLAZE")
  same(w.Secondary.withChance(using(move(53, 4))), true, "without the ability")
end

local function testSkillLink()
  local w, using, ad = hitWorld("SKILL_LINK")
  local roll, M = ad.roll, using(move(3, 29))
  w.Hit.run(M)
  same(M.hits, 5, "five hits")
  same(M.later, 0, "and no other roll")
  same(ad.roll, roll, "the dice are back")
  M = using({ numId = 3, effect = 29, explode = true })
  t.check(not pcall(w.Hit.run, M) and ad.roll == roll, "after an error too")
  M = using(move(24, 44))
  w.Hit.run(M)
  same(M.hits, 2, "a move of two hits is left alone")
end

local function testScrappy()
  local function immune(ability)
    local w, using = hitWorld(ability)
    local got
    w.Engine.forEachTarget(using(move(1)), function()
      got = select(2, w.Types.typeCalc(NORMAL, GHOST, GHOST)).immune
    end)
    return got, select(2, w.Types.typeCalc(NORMAL, GHOST, GHOST)).immune
  end
  local during, after = immune("SCRAPPY")
  same(during, false, "Scrappy hits a Ghost")
  same(after, true, "only while it moves")
  same((immune("BLAZE")), true, "no other ability does")
end

local function testIntimidate()
  local said, asked = {}, 0
  local Abilities = {
    id = function(key) return key end, name = function(key) return key end,
    runIntimidate = function() asked = asked + 1; return true end,
  }
  Intimidate.install({ Abilities = Abilities, Patch = Patch, Secondary = { statAnimArg = function() end } })
  local me = { ability = "INTIMIDATE", expIntimidatePending = true }
  local a, b = { ability = "SCRAPPY", stages = {} }, { ability = "BLAZE", stages = {} }
  local ad = { _st = { double = true }, activeBattlers = function() return { me, a, b } end,
    foesOf = function() return { a, b } end, abilityOf = function(_, x) return x.ability end,
    isFainted = function() return false end, ownSide = function() end, playAnim = function() end,
    sayText = function(_, id) said[#said + 1] = id end }
  same(Abilities.runIntimidate(ad), true, "one Pokemon at a time")
  same(a.stages.attack, nil, "Scrappy does not feel it")
  same(b.stages.attack, -1, "its partner does")
  same(table.concat(said, " "), "STRINGID_PREVENTEDFROMWORKING STRINGID_PKMNCUTSATTACKWITH", "each with its line")
  same(Abilities.runIntimidate(ad), false, "and only once")
  a.ability = "BLAZE"
  Abilities.runIntimidate(ad)
  same(asked, 1, "with none of ours the engine does it")
end

local function testStorm()
  local Rules = { weather = { kind = function(k) return k end } }
  local Residuals = { tickWeather = function(ad)
    ad.hurt = ad:abilityOf({}) ~= "SAND_VEIL" and not ad:hasType({}, 15)
  end }
  Guard.install({ Residuals = Residuals, Rules = Rules, Patch = Patch })
  local ad = { _st = { weather = "SAND" }, abilityOf = function() return "SAND_FORCE" end,
    hasType = function() return false end }
  Residuals.tickWeather(ad)
  same(ad.hurt, false, "a sandstorm spares Sand Force")
  same(ad:abilityOf({}), "SAND_FORCE", "which has its name back")
  ad._st.weather = "HAIL"
  Residuals.tickWeather(ad)
  same(ad.hurt, true, "hail does not")
end

local function testReading()
  local of = Reading.new({ [1001] = "SHEER_FORCE", [22] = "INTIMIDATE" })
  same(of({ ability = 1001 }), "SHEER_FORCE", "the battler's")
  same(of({ mon = { ability = 22 } }), "INTIMIDATE", "its Pokemon's")
  same(of({ ability = 22, expTracedAbility = "SHEER_FORCE" }), "SHEER_FORCE", "the one it traced")
  same(of(nil), nil, "nobody")
end

for _, test in ipairs({ testTraits, testPower, testDamage, testAnalytic, testNumbers, testSheerForce, testSkillLink,
  testScrappy, testIntimidate, testStorm, testReading }) do test() end
t.finish()
