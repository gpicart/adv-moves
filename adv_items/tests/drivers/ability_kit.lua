-- What the drivers of the hidden abilities share: a real battle, both sides
-- set to known numbers, a whole move with chosen dice, and what was said.
--   local K = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_items/tests/drivers/ability_kit.lua")
-- K.E holds the engine's modules and the battle, K.A the abilities' numbers.
local U = require("tests.drivers.util")

local K = { E = { said = {} }, A = {}, fails = 0, checks = 0 }
local E, A = K.E, K.A
K.version = os.getenv("ADV_DRIVER_VERSION") or "?"
K.PLAIN = 51  -- KEEN_EYE, which does nothing in these checks

local NORMAL, WATER = 0, 11
local ENGINE = { Damage = "damage", Engine = "engine", Moves = "moves", Rules = "rules", Abilities = "abilities",
  Residuals = "residual_handlers", State = "state", Hit = "effects.hit" }

function K.check(cond, msg)
  K.checks = K.checks + 1
  if not cond then K.fails = K.fails + 1 end
  print((cond and "PASS " or "FAIL ") .. K.version .. ": " .. msg)
end

function K.near(got, want, msg)
  K.check(math.abs(got - want) <= 3, ("%s: %s, expected %s"):format(msg, got, want))
end

local function anyTrainer(double)
  local Trainers = require("src.core.game3.scripting.trainers")
  for id = 1, 700 do
    local foe = Trainers.foeFromId(id)
    if foe and foe.party and #foe.party > (double and 1 or 0) then return foe end
  end
end

local function hear()
  local say, sayText = E.ad.say, E.ad.sayText
  E.ad.sayText = function(self, id, ...) E.said[#E.said + 1] = id return sayText(self, id, ...) end
  E.ad.say = function(self, text, ...) E.said[#E.said + 1] = text return say(self, text, ...) end
end

local function startBattle(game, double)
  local Party, session = require("src.core.game3.party"), require("src.core.game3.runtime").getSession()
  for _ = 1, double and 2 or 1 do Party.giveMon(assert(session), 150, 70) end
  E.Bridge = require("src.core.game3.battle_bridge")
  local foe = anyTrainer(double)
  assert(E.Bridge.start(nil, game, foe, { headless = true, autoFight = false, fade = false, double = double }))
  for name, path in pairs(ENGINE) do E[name] = require("src.core.game3.battle." .. path) end
  local Battle = require("src.core.game3.battle")
  E.st, E.ad = Battle.getState(), Battle._adapter
  E.me, E.them = E.st.player, E.st.enemy
  for number, key in pairs(require("src.core.game3.battle.adapter").ABILITY_BY_ID) do A[key] = number end
  hear()
end

-- Every stat at its own level.
function K.level() return { attack = 0, defense = 0, speed = 0, spAtk = 0, spDef = 0, accuracy = 0, evasion = 0 } end

-- Both sides as new: mine Normal, theirs Water, 300 and 999 HP, nobody with
-- an ability that counts.  `more` changes what a check needs.
function K.reset(more)
  more = more or {}
  local a, d = E.me.mon, E.them.mon
  a.attack, a.spAtk, a.maxHp, a.hp = 300, 300, 300, more.hp or 300
  d.defense, d.spDef, d.maxHp, d.hp = 200, 200, 999, more.full and 999 or 998
  E.me.type1, E.me.type2 = more.mine or NORMAL, more.mine or NORMAL
  E.them.type1, E.them.type2 = more.theirs or WATER, more.theirs or WATER
  E.me.ability, E.them.ability = more.ability or K.PLAIN, more.guard or K.PLAIN
  E.me.item, E.them.item, E.me.stages, E.them.stages = more.item or 0, more.theirItem or 0, K.level(), K.level()
  E.ad:clearStatus(E.me)
  E.ad:clearStatus(E.them)
  E.me.status, E.me.mon.status = more.status, more.status
  E.them.flinched, E.said, E.st.weather, E.st.weatherTurns = nil, {}, more.weather, 0
  E.me.expMovedThisTurn, E.them.expMovedThisTurn = nil, nil
  E.me.confusionTurns, E.them.confusionTurns = nil, nil
  for _, battler in ipairs({ E.me, E.them }) do
    if battler.mon.pp then battler.mon.pp[1] = 30 end
    for _, key in ipairs({ "expDisabledMove", "expDisableTurns", "disabled", "expLockedMove", "expRampageTurns",
      "expKnockedOff", "_faintAnnounced", "fainted", "advProtean", "transformed",
      "expTransform", "expCursed", "expNightmare", "expTrapTurns", "substituteHP", "expMagicCoat", "focusEnergy",
      "expFocusEnergy", "expTracedAbility", "expTraced", "expTracePending",
      "expSeeded", "leechSeed" }) do battler[key] = nil end
  end
end

-- A whole move of mine, or theirs with `more.by`.  It does not miss, unless
-- `more.aim` is false; with `more.both`, nor does what comes back.  `dice` answers the engine's rolls; nil leaves them
-- alone.  Returns the HP the other side lost.
function K.use(move, more, dice)
  K.reset(more)
  local user, target = E.me, E.them
  if more and more.by then user, target = target, user end
  if not (more and more.aim == false) then user.stages.accuracy = 6 end
  if more and more.both then target.stages.accuracy = 6 end
  local roll, before = E.ad.roll, target.mon.hp
  if dice then E.ad.roll = function(_, low, high) return dice(low, high) end end
  E.Engine.resolveMove(user, target, move, 1, E.ad, E.st, {})
  E.ad.roll = roll
  return before - target.mon.hp
end

function K.lowest(low) return low end

function K.heard(what)
  for _, said in ipairs(E.said) do if tostring(said):find(what, 1, true) then return true end end
  return false
end

-- The driver: a new game, one battle and the steps in it.
function K.driver(steps, double)
  return function(game)
    for _ = 1, 900 do
      if game.phase == "boot" and game.boot then break end
      U.wait(1)
    end
    game:_handleBootAction({ action = "new_game", name = "ADV" })
    U.wait(240)
    local ok, err = pcall(function()
      local exports = assert(game.mods.exports.adv_items, "adv_items did not load")
      E.exports, E.items = game.mods.exports, {}
      for _, row in ipairs(exports.Items.ROWS) do E.items[row[1]] = row[2] end
      startBattle(game, double)
      for _, step in ipairs(steps) do step() end
      E.Bridge.finishPending("win")
    end)
    if not ok then K.check(false, "error: " .. tostring(err)) end
    print(("ADV %s: %d/%d checks passed"):format(K.version, K.checks - K.fails, K.checks))
    love.event.quit(K.fails == 0 and 0 or 1)
  end
end

return K
