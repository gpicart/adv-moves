-- Driver: Air Balloon, Weakness Policy, Flame Orb and Toxic Orb in real
-- Gen 3 battles (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/item_answers.lua
-- Each item against what sets it off and what does not, for both sides, in
-- single and double battles.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local fails, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end

local TACKLE, EARTHQUAKE, FISSURE, SURF, DOUBLE_KICK, SEISMIC_TOSS = 33, 89, 90, 57, 24, 69
local KNOCK_OFF, RECYCLE, TRICK, TELEPORT = 282, 278, 271, 100
local NORMAL, POISON, FIRE, GRASS, PSYCHIC = 0, 3, 10, 12, 14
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

local function comesIn(battler)
  local said, before = {}, E.ad._say
  E.ad._say = function(text) said[#said + 1] = text end
  E.Engine.switchInEffects(E.st, E.ad, battler, { spikes = true })
  E.ad._say = before
  return table.concat(said, " / "):gsub("\n", " ")
end

local function endTurn() E.Residuals.runTurn(E.ad) end

local function checkBalloonMoves()
  reset(0, N.AIR_BALLOON)
  local lost, said = use(E.me, E.them, EARTHQUAKE)
  check(lost == 0 and E.them.item ~= 0 and said:lower():find("affect"), "Air Balloon: no Earthquake: " .. said)
  reset(N.AIR_BALLOON)
  check(use(E.them, E.me, EARTHQUAKE) == 0, "Air Balloon: nor against mine")
  reset(0, N.AIR_BALLOON)
  lost, said = use(E.me, E.them, TACKLE)
  check(lost > 0 and E.them.item == 0 and said:find("popped"), "Air Balloon: Tackle pops it: " .. said)
  check(use(E.me, E.them, EARTHQUAKE) > 0, "Air Balloon: then Earthquake hits")
  use(E.them, E.them, RECYCLE)
  check(E.them.item == 0, "Air Balloon: Recycle does not mend it")
  reset(0, N.AIR_BALLOON)
  E.them.substituteHP = 200
  use(E.me, E.them, TACKLE)
  check(E.them.item ~= 0, "Air Balloon: a Substitute saves it")
  reset(0, N.AIR_BALLOON)
  E.them.expIngrain = true
  check(use(E.me, E.them, EARTHQUAKE) > 0, "Air Balloon: Ingrain holds it down")
  reset(0, N.AIR_BALLOON)
  said = select(2, use(E.me, E.them, KNOCK_OFF))
  check(E.them.item == 0 and said:find("Foe") and said:find("popped"), "Air Balloon: Knock Off pops it: " .. said)
end

local function checkFissure()
  local hits = { [0] = 0, [N.AIR_BALLOON] = 0 }
  for item in pairs(hits) do
    for _ = 1, 60 do
      reset(0, item)
      E.me.mon.level, E.them.mon.level = 50, 20
      if use(E.me, E.them, FISSURE) > 0 then hits[item] = hits[item] + 1 end
    end
  end
  check(hits[0] > 10 and hits[N.AIR_BALLOON] == 0,
    ("Air Balloon: Fissure hits %d of 60, without it %d"):format(hits[N.AIR_BALLOON], hits[0]))
end

local function checkGround()
  reset(0, N.AIR_BALLOON)
  E.st.enemySide.hazards.spikes, E.st.enemySide.advToxicSpikes = 3, 2
  local said = comesIn(E.them)
  check(E.them.mon.hp == 800 and not E.ad:status(E.them), "Air Balloon: no Spikes")
  check(said:find("floats"), "Air Balloon: said on coming in: " .. said)
  E.them.item = 0
  comesIn(E.them)
  check(E.them.mon.hp == 600, "without it, Spikes: " .. 800 - E.them.mon.hp)
  if require("src.core.game3.battle.moves").numForName("TOXIC_SPIKES") then
    check(E.ad:status(E.them) == "TOX", "without it, Toxic Spikes")
  end
  reset(N.AIR_BALLOON)
  E.them.ability = 71
  check(E.Engine.canSwitch(E.st, E.ad, E.me) == true, "Air Balloon: Arena Trap does not hold it")
  E.me.item = 0
  check(E.Engine.canSwitch(E.st, E.ad, E.me) == false, "without it, Arena Trap holds")
  E.me.item, E.them.ability = N.AIR_BALLOON, 23
  check(E.Engine.canSwitch(E.st, E.ad, E.me) == false, "Air Balloon: Shadow Tag still holds")
end

local function checkTeleport()
  local wild, over = E.st.wild, E.st.over
  local function leaves(item)
    reset(item)
    E.them.ability, E.st.wild, E.st.over = 71, true, false
    local _, said = use(E.me, E.me, TELEPORT)
    E.st.over = over
    return said:lower():find("fled") ~= nil
  end
  check(leaves(N.AIR_BALLOON) and not leaves(0), "Air Balloon: Teleport out of Arena Trap")
  E.st.wild = wild
end

-- What the AI's scripts read of my Pokemon, and its damage estimate.
local function checkAi()
  local Cmds, units = require("src.core.game3.battle.ai_cmds"), require("src.core.game3.battle.types").AI_EFFECTIVENESS
  local function thinks(item)
    reset(item)
    local jumped
    local vm = { user = E.them, target = E.me, moveConsidered = EARTHQUAKE, st = E.st, ip = 1, script = {},
      jump = function() jumped = true end }
    Cmds.CMD.if_type_effectiveness(vm, { effectiveness = units.x0, target = "there" })
    return jumped == true, Cmds.ai_damage(vm, EARTHQUAKE, 1)
  end
  local none, damage = thinks(N.AIR_BALLOON)
  check(none and damage <= 1, "Air Balloon: the AI knows Earthquake does nothing")
  none, damage = thinks(0)
  check(not none and damage > 1, "without it, it does")
end

local function raised(b) return (b.stages.attack or 0), (b.stages.spAtk or 0) end

local function checkPolicy()
  local function hit(move, theirType, prepare)
    reset(0, N.WEAK_POLICY, theirType)
    if prepare then prepare(E.them) end
    local _, said = use(E.me, E.them, move)
    local a, s = raised(E.them)
    return a == 2 and s == 2 and E.them.item == 0, a == 0 and s == 0 and E.them.item ~= 0, said
  end
  local yes, _, said = hit(SURF, FIRE)
  local no
  check(yes, "Weakness Policy: Surf on a Fire type: " .. said)
  _, no = hit(SURF, NORMAL)
  check(no, "Weakness Policy: not a neutral hit")
  _, no = hit(SURF, GRASS)
  check(no, "Weakness Policy: not a resisted one")
  _, no = hit(SURF, FIRE, function(b) b.substituteHP = 300 end)
  check(no, "Weakness Policy: not through a Substitute")
  _, no = hit(SEISMIC_TOSS, NORMAL)
  check(no, "Weakness Policy: not fixed damage")
  yes = hit(DOUBLE_KICK, NORMAL)
  check(yes, "Weakness Policy: once for two hits")
  _, _, said = hit(KNOCK_OFF, PSYCHIC)
  check(raised(E.them) == 2, "Weakness Policy: before Knock Off takes it: " .. said)
  hit(SURF, FIRE, function(b) b.stages = { attack = 6, spAtk = 6 } end)
  check(E.them.item ~= 0, "Weakness Policy: kept when both are full")
  hit(SURF, FIRE, function(b) b.mon.hp = 1 end)
  check(E.them.mon.hp == 0 and raised(E.them) == 0, "Weakness Policy: not when it faints")
  reset(N.WEAK_POLICY)
  E.me.type1, E.me.type2 = FIRE, FIRE
  use(E.them, E.me, SURF)
  check(raised(E.me) == 2, "Weakness Policy: mine too")
end

local function checkOrbs()
  local function after(item, prepare)
    reset(item)
    if prepare then prepare() end
    endTurn()
    return E.ad:status(E.me), 800 - E.me.mon.hp
  end
  local status, lost = after(N.FLAME_ORB)
  check(status == "BRN" and lost == 0, "Flame Orb: a burn at the end of the turn, free that turn")
  endTurn()
  check(800 - E.me.mon.hp == 100, "Flame Orb: an eighth the next one: " .. 800 - E.me.mon.hp)
  check(E.me.item == N.FLAME_ORB, "Flame Orb: kept")
  status, lost = after(N.TOXIC_ORB)
  check(status == "TOX" and lost == 0, "Toxic Orb: badly poisoned, free that turn")
  endTurn()
  endTurn()
  check(800 - E.me.mon.hp == 150, "Toxic Orb: a sixteenth, then two: " .. 800 - E.me.mon.hp)
  check(after(N.FLAME_ORB, function() E.me.type1 = FIRE end) == nil, "Flame Orb: not a Fire type")
  check(after(N.TOXIC_ORB, function() E.me.type1 = POISON end) == nil, "Toxic Orb: not a Poison type")
  check(after(N.FLAME_ORB, function() E.me.ability = 41 end) == nil, "Flame Orb: not Water Veil")
  check(after(N.TOXIC_ORB, function() E.me.ability = 17 end) == nil, "Toxic Orb: not Immunity")
  check(after(N.FLAME_ORB, function() E.st.playerSide.expSafeguardTurns = 5 end) == "BRN",
    "Flame Orb: Safeguard does not stop it")
  status = after(N.FLAME_ORB, function() E.ad:applyStatus(E.me, "PAR", E.them) end)
  check(status == "PAR", "Flame Orb: an earlier status stays")
  reset(N.TOXIC_ORB)
  use(E.me, E.them, TRICK)
  endTurn()
  check(E.them.item == N.TOXIC_ORB and E.ad:status(E.them) == "TOX", "Toxic Orb: works for whoever Trick gives it")
end

local function checkDoubles(game)
  startBattle(game, true)
  local other, partner = E.State.battler(E.st, 3), E.State.battler(E.st, 2)
  check(E.st.double == true and other ~= nil, "a double battle")
  reset(0, N.AIR_BALLOON)
  if partner then partner.item = N.AIR_BALLOON end
  use(E.me, E.them, EARTHQUAKE)
  check(E.them.mon.hp == 800 and other.mon.hp < 800, "doubles: Earthquake passes under one and hits the other")
  check(not partner or partner.mon.hp == 800, "doubles: and under my partner")
  reset(0, N.WEAK_POLICY, FIRE)
  other.item = N.WEAK_POLICY
  use(E.me, E.them, SURF)
  check(raised(E.them) == 2 and raised(other) == 0, "doubles: Surf sets off only the one it is strong against")
  E.Bridge.finishPending("win")
  U.wait(60)
end

local function load(game)
  local exports = assert(game.mods.exports.adv_items, "adv_items did not load")
  for _, row in ipairs(exports.Items.ROWS) do N[row[1]] = row[2] end
  E.Bridge, E.Battle = require("src.core.game3.battle_bridge"), require("src.core.game3.battle")
  E.Engine, E.State = require("src.core.game3.battle.engine"), require("src.core.game3.battle.state")
  E.Residuals = require("src.core.game3.battle.residuals")
end

local function run(game)
  load(game)
  local session = assert(require("src.core.game3.runtime").getSession())
  local Party = require("src.core.game3.party")
  Party.giveMon(session, 150, 70)
  Party.giveMon(session, 151, 70)
  startBattle(game)
  local Moves = require("src.core.game3.battle.moves")
  assert(Moves.romReady())
  for _, move in ipairs({ TACKLE, FISSURE, TRICK }) do Moves._rom[move].accuracy = 100 end
  checkBalloonMoves()
  checkFissure()
  checkGround()
  checkAi()
  checkPolicy()
  checkOrbs()
  checkTeleport()
  E.Bridge.finishPending("win")
  U.wait(60)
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
