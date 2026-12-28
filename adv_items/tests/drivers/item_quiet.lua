-- Driver: the weather rocks, Light Clay, Big Root, Wide Lens and Power Herb
-- in real Gen 3 battles (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/item_quiet.lua
-- Each item's number through the engine's own moves and end of turn, Power
-- Herb back in the party after the battle.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local fails, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end

local SUNNY_DAY, RAIN_DANCE, SANDSTORM, HAIL = 241, 240, 201, 258
local REFLECT, LIGHT_SCREEN, GIGA_DRAIN = 115, 113, 202
local SOLAR_BEAM, FLY, SKULL_BASH, TACKLE, RECYCLE = 76, 19, 130, 33, 278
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

-- Both sides fresh: Normal, full HP, no ability, no weather, no screens.
local function reset(mine, theirs)
  for id = 0, 3 do
    local b = E.State.battler(E.st, id)
    if b then
      b.item, b.stages, b.fainted, b.expUsedHeldItem = 0, {}, false, nil
      b.type1, b.type2, b.ability, b.expSeeded, b.expIngrain = 0, 0, 0, nil, nil
      b.twoTurnMove, b.expLockedMove, b.semiInvulnerable, b.onAir = nil, nil, nil, nil
      b.mon.maxHp, b.mon.hp, b.mon.defense, b.mon.spDef, b.mon.status = 800, 800, 100, 100, nil
      b.mon.attack, b.mon.spAtk = 60, 60
      b.mon.pp = { 9, 9, 9, 9 }
    end
  end
  E.me.item, E.them.item = mine or 0, theirs or 0
  E.st.weather, E.st.weatherTurns = nil, 0
  for _, side in ipairs({ E.st.playerSide, E.st.enemySide }) do
    side.expReflectTurns, side.expLightScreenTurns = nil, nil
  end
end

local function use(user, target, move)
  E.Engine.resolveMove(user, target, move, 1, E.ad, E.st, {})
end

-- How many ends of turn the weather lasts.
local function weatherLasts(item, move)
  reset(item)
  use(E.me, E.them, move)
  local turns = 0
  while E.st.weather and turns < 20 do
    E.Handlers.tickWeather(E.ad)
    turns = turns + 1
  end
  return turns
end

local function checkLengths()
  for _, row in ipairs({ { "HEAT_ROCK", SUNNY_DAY, RAIN_DANCE }, { "DAMP_ROCK", RAIN_DANCE, HAIL },
    { "SMOOTH_ROCK", SANDSTORM, SUNNY_DAY }, { "ICY_ROCK", HAIL, SANDSTORM } }) do
    local own, other, bare = weatherLasts(N[row[1]], row[2]), weatherLasts(N[row[1]], row[3]), weatherLasts(0, row[2])
    check(own == 8 and other == 5 and bare == 5,
      ("%s: %d turns, another weather %d, without it %d"):format(row[1], own, other, bare))
  end
  for _, row in ipairs({ { "Reflect", REFLECT, "expReflectTurns" },
    { "Light Screen", LIGHT_SCREEN, "expLightScreenTurns" } }) do
    reset(N.LIGHT_CLAY)
    use(E.me, E.them, row[2])
    use(E.them, E.me, row[2])
    check(E.st.playerSide[row[3]] == 8 and E.st.enemySide[row[3]] == 5,
      ("Light Clay: %s %s turns, the foe's %s"):format(row[1], tostring(E.st.playerSide[row[3]]),
        tostring(E.st.enemySide[row[3]])))
  end
end

local function drained(item, move)
  reset(item)
  E.me.mon.hp = 100
  use(E.me, E.them, move)
  return 800 - E.them.mon.hp, E.me.mon.hp - 100
end

local function endTurn()
  E.Residuals.runTurn(E.ad)
end

local function checkBigRoot()
  local dealt, got = drained(N.BIG_ROOT, GIGA_DRAIN)
  check(dealt > 0 and got == math.floor(math.floor(dealt / 2) * 1.3), ("Big Root: %d back of %d"):format(got, dealt))
  dealt, got = drained(0, GIGA_DRAIN)
  check(got == math.floor(dealt / 2), ("without it: %d back of %d"):format(got, dealt))
  local kiss = require("src.core.game3.battle.moves").numForName("DRAINING_KISS")
  if kiss then
    dealt, got = drained(N.BIG_ROOT, kiss)
    check(dealt > 0 and got == math.floor(math.floor(dealt * 3 / 4) * 1.3),
      ("Big Root, a new draining move: %d back of %d"):format(got, dealt))
  end
  reset(N.BIG_ROOT)
  E.me.mon.hp, E.them.expSeeded, E.them.expSeedSource = 100, true, E.me
  endTurn()
  check(E.them.mon.hp == 700 and E.me.mon.hp == 230, "Big Root, Leech Seed: " .. E.me.mon.hp - 100 .. " of 100")
  reset(N.BIG_ROOT)
  E.me.mon.hp, E.me.expIngrain = 100, true
  endTurn()
  check(E.me.mon.hp == 165, "Big Root, Ingrain: " .. E.me.mon.hp - 100 .. " of 50")
end

-- Hits of 1,000 uses of Tackle.
local function hitsOf(item)
  local hits = 0
  for _ = 1, 1000 do
    reset(item)
    use(E.me, E.them, TACKLE)
    if E.them.mon.hp < 800 then hits = hits + 1 end
  end
  return hits
end

local function checkWideLens()
  local rec = require("src.core.game3.battle.moves")._rom[TACKLE]
  local before = rec.accuracy
  rec.accuracy = 91
  local with = hitsOf(N.WIDE_LENS)
  check(with == 1000, "Wide Lens: 91 becomes 100: " .. with .. " hits of 1000")
  local without = hitsOf(0)
  check(without < 960 and without > 850, "without it: " .. without)
  rec.accuracy = before
end

local function checkPowerHerb()
  reset(0)
  use(E.me, E.them, SOLAR_BEAM)
  check(E.them.mon.hp == 800 and E.me.twoTurnMove ~= nil, "Solar Beam charges without it")
  reset(N.POWER_HERB)
  use(E.me, E.them, SOLAR_BEAM)
  check(E.them.mon.hp < 800 and E.me.twoTurnMove == nil and E.me.item == 0, "Power Herb: strikes at once, and is used")
  use(E.me, E.them, SOLAR_BEAM)
  check(E.me.twoTurnMove ~= nil, "Power Herb: the next one charges")
  reset(N.POWER_HERB)
  use(E.me, E.them, SKULL_BASH)
  check(E.them.mon.hp < 800 and E.me.stages.defense == 1, "Power Herb: Skull Bash, and its Defense")
  reset(N.POWER_HERB)
  use(E.me, E.them, FLY)
  check(E.me.item == 0 and not E.me.semiInvulnerable and E.me.twoTurnMove == nil, "Power Herb: Fly stays on the ground")
  local ghost = require("src.core.game3.battle.moves").numForName("PHANTOM_FORCE")
  if ghost then
    reset(N.POWER_HERB)
    E.them.type1, E.them.type2 = 14, 14
    use(E.me, E.them, ghost)
    check(E.them.mon.hp < 800 and not E.me.semiInvulnerable, "Power Herb: Phantom Force strikes at once")
  end
  reset(N.POWER_HERB)
  use(E.me, E.them, SOLAR_BEAM)
  use(E.me, E.me, RECYCLE)
  check(E.me.item == N.POWER_HERB, "Power Herb: Recycle brings it back")
end

-- In a double battle the engine names who fights by number.
local function checkByNumber()
  local me, them = E.State.idOf(E.me), E.State.idOf(E.them)
  local rec = require("src.core.game3.battle.moves")._rom[TACKLE]
  local before, hits = rec.accuracy, 0
  rec.accuracy = 91
  for _ = 1, 200 do
    reset(N.WIDE_LENS)
    use(me, them, TACKLE)
    if E.them.mon.hp < 800 then hits = hits + 1 end
  end
  rec.accuracy = before
  check(hits == 200, "Wide Lens, by number: " .. hits .. " hits of 200")
  reset(N.POWER_HERB)
  use(me, them, SOLAR_BEAM)
  check(E.them.mon.hp < 800 and E.me.item == 0, "Power Herb, by number: strikes at once, and is used")
end

local function checkPartyAfter(session)
  reset(N.POWER_HERB)
  local mon = E.State.partyMon(E.me)
  mon.item, mon.heldItem = N.POWER_HERB, N.POWER_HERB
  use(E.me, E.them, SOLAR_BEAM)
  local again = E.State.makeBattler(E.st.playerParty[1], "player", { partyIndex = 1, st = E.st })
  check(again.item == 0, "Power Herb: still used after switching out and in")
  E.Bridge.finishPending("win")
  U.wait(60)
  check(session.party[1].heldItem == N.POWER_HERB, "Power Herb: back on its holder after the battle")
end

local function run(game)
  local exports = assert(game.mods.exports.adv_items, "adv_items did not load")
  for _, row in ipairs(exports.Items.ROWS) do N[row[1]] = row[2] end
  E.Bridge, E.Battle = require("src.core.game3.battle_bridge"), require("src.core.game3.battle")
  E.Engine, E.State = require("src.core.game3.battle.engine"), require("src.core.game3.battle.state")
  E.Handlers = require("src.core.game3.battle.residual_handlers")
  E.Residuals = require("src.core.game3.battle.residuals")
  local session = assert(require("src.core.game3.runtime").getSession())
  require("src.core.game3.party").giveMon(session, 150, 70)
  session.party[1].item, session.party[1].heldItem = N.POWER_HERB, N.POWER_HERB
  startBattle(game)
  assert(require("src.core.game3.battle.moves").romReady())
  checkLengths()
  checkBigRoot()
  checkWideLens()
  checkPowerHerb()
  checkByNumber()
  checkPartyAfter(session)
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
