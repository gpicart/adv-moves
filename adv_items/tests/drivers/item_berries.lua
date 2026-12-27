-- Driver: the eighteen Berries that weaken a type, in real Gen 3 battles
-- (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/item_berries.lua
-- Each Berry against its own type, strong and neutral, and against another;
-- what does not use one; doubles; the party after the battle.  Prints
-- PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local fails, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end

local DOUBLE_KICK, SEISMIC_TOSS, SURF, TACKLE = 24, 69, 57, 33
local STRUGGLE, KNOCK_OFF, EXPLOSION, RECYCLE = 165, 282, 153, 278
local NORMAL, FIRE = 0, 10
local N, E = {}, {}

local function startBattle(game, double)
  local Trainers = require("src.core.game3.scripting.trainers")
  local foe
  for id = 1, 800 do
    foe = Trainers.foeFromId(id)
    if foe and foe.party and #foe.party > (double and 1 or 0) then break end
  end
  assert(E.Bridge.start(nil, game, foe, { headless = true, autoFight = false, fade = false, double = double }))
  E.st, E.ad = E.Battle.getState(), E.Battle._adapter
  E.me, E.them = E.st.player, E.st.enemy
end

-- Both sides fresh: Normal, full HP, no ability, no hazards.
local function reset(mine, theirs, theirType)
  for id = 0, 3 do
    local b = E.State.battler(E.st, id)
    if b then
      b.item, b.stages, b.fainted, b.expUsedHeldItem = 0, {}, false, nil
      b.type1, b.type2, b.ability, b.expIngrain, b.substituteHP = NORMAL, NORMAL, 0, nil, nil
      b.expKnockedOff, b.expTrapped, b.status, b.toxicCounter = nil, nil, nil, nil
      b.expProtected, b.confusionTurns, b.flinched = nil, nil, nil
      b.mon.maxHp, b.mon.hp, b.mon.defense, b.mon.spDef, b.mon.status = 800, 800, 100, 100, nil
      b.mon.attack, b.mon.spAtk = 60, 60
      b.mon.pp = { 9, 9, 9, 9 }
    end
  end
  E.me.item, E.them.item = mine or 0, theirs or 0
  if theirType then E.them.type1, E.them.type2 = theirType, theirType end
  E.st.knockedOff = nil
  for _, side in ipairs({ E.st.playerSide, E.st.enemySide }) do
    side.hazards, side.advToxicSpikes, side.expSafeguardTurns, side.expUsedHeldItem = {}, nil, nil, nil
  end
end

-- Uses a move; returns the HP the target lost and what was said.
local function use(user, target, move)
  local before = target.mon.hp
  local out = E.Engine.resolveMove(user, target, move, 1, E.ad, E.st, {})
  return before - target.mon.hp, table.concat(out, " / "):gsub("\n", " ")
end

-- The damage is the same every time: no critical hit, no random part.
local function steady()
  local Damage = require("src.core.game3.battle.damage")
  local calc = Damage.calc
  Damage.calc = function(a, d, move, opts)
    local fixed = {}
    for k, v in pairs(opts or {}) do fixed[k] = v end
    fixed.forceCrit, fixed.noRandom = false, true
    return calc(a, d, move, fixed)
  end
  require("src.core.game3.battle.damage_adjustment_rs").variance = function(_, damage) return damage end
end

-- A move of each type, a type it is strong against and one it is not.
local ROWS = {
  { "FIRE", 53, 12 }, { "WATER", 57, 10 }, { "ELECTRIC", 85, 11 }, { "GRASS", 75, 11 }, { "ICE", 58, 12 },
  { "FIGHTING", 280, 0, 10 }, { "POISON", 188, 12 }, { "GROUND", 89, 10 }, { "FLYING", 17, 12 }, { "PSYCHIC", 94, 3 },
  { "BUG", 324, 12 }, { "ROCK", 157, 10 }, { "GHOST", 247, 14, 10 }, { "DRAGON", 337, 16, 10 }, { "DARK", 242, 14, 10 },
  { "STEEL", 231, 5, 12 },
}

local function fairyRow()
  local move = require("src.core.game3.battle.moves").numForName("MOONBLAST")
  return move and { "FAIRY", move, 16, 0 }
end

-- The damage of `move` on a Pokemon of `theirType` that holds `item`.
local function hit(move, theirType, item, prepare)
  reset(0, item, theirType)
  if prepare then prepare(E.them) end
  return use(E.me, E.them, move)
end

local function checkType(berry, row, other)
  local name, move, weak = row[1], row[2], row[3]
  local full = hit(move, weak, 0)
  local halved, said = hit(move, weak, N[berry])
  check(full > 0 and halved == math.floor(full / 2) and E.them.item == 0,
    ("%s: %d becomes %d: %s"):format(berry, full, halved, said))
  check(use(E.me, E.them, move) >= full, berry .. ": only once")
  local neutral = row[4] or NORMAL
  local lost = hit(move, neutral, N[berry])
  check(lost > 0 and E.them.item ~= 0, berry .. ": not a neutral " .. name .. " hit")
  hit(move, weak, N[other])
  check(E.them.item ~= 0, other .. ": not " .. name)
end

local function checkTypes(berryOf)
  local rows = {}
  for i, row in ipairs(ROWS) do rows[i] = row end
  rows[#rows + 1] = fairyRow()
  for i, row in ipairs(rows) do checkType(berryOf[row[1]], row, berryOf[rows[i % #rows + 1][1]]) end
  local full, halved = hit(TACKLE, FIRE, 0), hit(TACKLE, FIRE, N.CHILAN_BERRY)
  check(halved == math.floor(full / 2) and E.them.item == 0, ("Chilan: %d becomes %d"):format(full, halved))
end

local function checkRules()
  local kicks = hit(DOUBLE_KICK, NORMAL, 0)
  local lost = hit(DOUBLE_KICK, NORMAL, N.CHOPLE_BERRY)
  check(lost == math.floor(kicks / 4) + kicks / 2, ("the first of two hits only: %d of %d"):format(lost, kicks))
  hit(SEISMIC_TOSS, NORMAL, N.CHOPLE_BERRY)
  check(E.them.item ~= 0, "not fixed damage")
  hit(STRUGGLE, NORMAL, N.CHILAN_BERRY)
  check(E.them.item ~= 0, "not Struggle")
  hit(SURF, FIRE, N.PASSHO_BERRY, function(b) b.substituteHP = 500 end)
  check(E.them.item ~= 0, "not through a Substitute")
  hit(SURF, FIRE, N.PASSHO_BERRY, function(b) b.expProtected = true end)
  check(E.them.item ~= 0, "not behind Protect")
  local boom, said = hit(EXPLOSION, FIRE, N.CHILAN_BERRY)
  check(E.them.item == 0, ("Explosion too: %d: %s"):format(boom, said))
  hit(SURF, FIRE, N.PASSHO_BERRY)
  use(E.them, E.them, RECYCLE)
  check(E.them.item == N.PASSHO_BERRY, "Recycle brings it back")
  local full = hit(KNOCK_OFF, 14, 0)
  local halved = hit(KNOCK_OFF, 14, N.COLBUR_BERRY)
  check(halved == math.floor(full / 2), "Colbur eats before Knock Off takes it")
end

local function checkAi()
  local Cmds = require("src.core.game3.battle.ai_cmds")
  local function guess(item)
    reset(item)
    E.me.type1, E.me.type2 = FIRE, FIRE
    return Cmds.ai_damage({ user = E.them, target = E.me, st = E.st }, SURF, 1)
  end
  check(guess(0) == guess(N.PASSHO_BERRY), "the AI does not count it")
  local full = use(E.them, E.me, SURF)
  reset(0)
  E.me.type1, E.me.type2 = FIRE, FIRE
  check(use(E.them, E.me, SURF) > full, "mine works too")
end

local function checkBugBite()
  local move = require("src.core.game3.battle.moves").numForName("BUG_BITE")
  if not move then return end
  local _, said = hit(move, NORMAL, N.OCCA_BERRY)
  check(E.them.item == 0, said .. ": Bug Bite takes one")
end

local function checkPartyAfter(session)
  reset(N.PASSHO_BERRY)
  E.me.type1, E.me.type2 = FIRE, FIRE
  local mon = E.State.partyMon(E.me)
  mon.item, mon.heldItem = N.PASSHO_BERRY, N.PASSHO_BERRY
  local _, said = use(E.them, E.me, SURF)
  check(E.me.item == 0, said .. ": used in this battle")
  E.Bridge.finishPending("win")
  U.wait(60)
  check(session.party[1].heldItem == N.PASSHO_BERRY, "and back after it")
end

local function checkDoubles(game)
  startBattle(game, true)
  local other = E.State.battler(E.st, 3)
  reset(0, N.PASSHO_BERRY, FIRE)
  other.item, other.type1, other.type2 = N.OCCA_BERRY, FIRE, FIRE
  use(E.me, E.them, SURF)
  local mine, its = 800 - E.them.mon.hp, 800 - other.mon.hp
  check(E.them.item == 0 and other.item ~= 0 and mine == math.floor(its / 2),
    ("doubles: Surf, %d and %d"):format(mine, its))
  E.Bridge.finishPending("win")
end

local function run(game)
  local exports = assert(game.mods.exports.adv_items, "adv_items did not load")
  for _, row in ipairs(exports.Items.ROWS) do N[row[1]] = row[2] end
  E.Bridge, E.Battle = require("src.core.game3.battle_bridge"), require("src.core.game3.battle")
  E.Engine, E.State = require("src.core.game3.battle.engine"), require("src.core.game3.battle.state")
  local session = assert(require("src.core.game3.runtime").getSession())
  local Party = require("src.core.game3.party")
  Party.giveMon(session, 150, 70)
  Party.giveMon(session, 151, 70)
  startBattle(game)
  local Moves = require("src.core.game3.battle.moves")
  assert(Moves.romReady())
  for _, move in pairs(Moves._rom) do if (move.accuracy or 0) > 0 then move.accuracy = 100 end end
  steady()
  checkTypes(exports.Items.BERRY_OF)
  checkRules()
  checkAi()
  checkBugBite()
  checkPartyAfter(session)
  checkDoubles(game)
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  local ok, err = pcall(run, game)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
