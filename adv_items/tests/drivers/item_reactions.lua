-- Driver: the held items that limit or answer a move, in real Gen 3 battles
-- (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/item_reactions.lua
-- The Choice lock, Assault Vest, Focus Sash and Rocky Helmet in a single
-- battle, what the party holds after it, and Life Orb and Rocky Helmet in a
-- double one.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local fails, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end

local TACKLE, SURF, DOUBLE_KICK, GROWL, TAIL_WHIP, LEER, HARDEN = 33, 57, 24, 45, 39, 43, 106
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

-- Both sides fresh: full HP, no stages, these items and my four moves.
local function reset(mine, theirs, moves)
  for id = 0, 3 do
    local b = E.State.battler(E.st, id)
    if b then
      b.item, b.stages, b.choicedMove, b.fainted, b.expUsedHeldItem = 0, {}, nil, false, nil
      b.type1, b.type2, b.ability = 0, 0, 0
      b.mon.maxHp, b.mon.hp, b.mon.defense, b.mon.spDef, b.mon.status = 300, 300, 500, 500, nil
    end
  end
  E.me.item, E.them.item = mine or 0, theirs or 0
  E.me.mon.attack, E.me.mon.spAtk = 20, 20
  E.me.mon.moves, E.me.mon.pp = moves or { TACKLE, SURF, GROWL, LEER }, { 9, 9, 9, 9 }
end

local function use(user, target, move)
  E.Engine.resolveMove(user, target, move, 1, E.ad, E.st, {})
end

local function menu(slot) return E.Commands.selectionError(E.st, slot, 0) end

local function checkLock()
  for _, id in ipairs({ "CHOICE_SPECS", "CHOICE_SCARF" }) do
    reset(N[id])
    check(menu(1) == nil and menu(2) == nil, id .. ": any move at first")
    use(E.me, E.them, SURF)
    check(E.me.choicedMove == SURF, id .. ": locked into Surf after using it")
    check(menu(2) == nil, id .. ": Surf can go on")
    local said = tostring(menu(1))
    check(said:find("CHOICE") and said:upper():find("SURF"), id .. ": the menu says so: " .. said:gsub("\n", " / "))
    local bad = E.Engine.moveLimitations(E.me, E.ad)
    check(bad[1] and not bad[2] and bad[3], id .. ": the AI's list agrees")
    E.me.mon.pp[2] = 0
    local act = E.Commands.fightShortcut(E.st, 0)
    check(act and act.move == "STRUGGLE", id .. ": Struggle once Surf has no PP")
    E.me.mon.pp[2], E.me.item = 9, 0
    check(menu(1) == nil, id .. ": free once the item is gone")
  end
end

local function checkVest()
  reset(N.ASSAULT_VEST)
  check(menu(1) == nil and menu(2) == nil, "Assault Vest: attacks are allowed")
  check(tostring(menu(3)):find("ASSAULT VEST"), "Assault Vest: Growl is not: " .. tostring(menu(3)):gsub("\n", " / "))
  local bad = E.Engine.moveLimitations(E.me, E.ad)
  check(bad[3] and bad[4] and not bad[1], "Assault Vest: nor for the AI")
  reset(N.ASSAULT_VEST, 0, { GROWL, TAIL_WHIP, LEER, HARDEN })
  local act = E.Commands.fightShortcut(E.st, 0)
  check(act and act.move == "STRUGGLE", "Assault Vest: Struggle with four status moves")
end

local function checkSash()
  reset(0, N.FOCUS_SASH)
  E.me.mon.attack = 20000
  use(E.me, E.them, TACKLE)
  check(E.them.mon.hp == 1 and E.them.item == 0, "Focus Sash: 1 HP left, and used")
  use(E.me, E.them, TACKLE)
  check(E.them.mon.hp == 0, "Focus Sash: the second hit gets through")
  reset(0, N.FOCUS_SASH)
  use(E.me, E.them, TACKLE)
  check(E.them.item == N.FOCUS_SASH and E.them.mon.hp > 1, "Focus Sash: a weak hit does not use it")
  E.me.mon.attack = 20000
  use(E.me, E.them, TACKLE)
  check(E.them.mon.hp == 0, "Focus Sash: nothing once hurt")
  reset(0, N.FOCUS_SASH)
  E.me.mon.attack = 20000
  use(E.me, E.them, DOUBLE_KICK)
  check(E.them.mon.hp == 0, "Focus Sash: two hits get through")
end

-- My own holder uses its Sash, leaves and comes back.
local function checkSashSwitch()
  reset(N.FOCUS_SASH, 0)
  local mon = E.State.partyMon(E.me)
  mon.item, mon.heldItem = N.FOCUS_SASH, N.FOCUS_SASH
  E.them.mon.attack, E.me.mon.defense = 20000, 5
  use(E.them, E.me, TACKLE)
  check(E.me.mon.hp == 1 and E.me.item == 0, "Focus Sash: mine holds too")
  local again = E.State.makeBattler(E.st.playerParty[1], "player", { partyIndex = 1, st = E.st })
  check(again.item == 0, "Focus Sash: still used after switching out and in")
end

local function checkHelmet()
  reset(0, N.ROCKY_HELMET)
  use(E.me, E.them, TACKLE)
  check(E.me.mon.hp == 250, "Rocky Helmet: Tackle costs a sixth: " .. E.me.mon.hp)
  local rough = require("src.core.game3.battle.moves").numForName("PLAY_ROUGH")
  if rough then
    reset(0, N.ROCKY_HELMET)
    for _ = 1, 20 do  -- it can miss
      if E.them.mon.hp < 300 then break end
      use(E.me, E.them, rough)
    end
    check(E.me.mon.hp == 250, "Rocky Helmet: a new contact move costs it too: " .. E.me.mon.hp)
  end
  reset(0, N.ROCKY_HELMET)
  use(E.me, E.them, SURF)
  check(E.me.mon.hp == 300, "Rocky Helmet: Surf costs nothing")
  E.them.substituteHP = 200
  use(E.me, E.them, TACKLE)
  check(E.me.mon.hp == 300, "Rocky Helmet: nor does a Substitute")
  E.them.substituteHP = nil
  reset(N.LIFE_ORB, N.ROCKY_HELMET)
  use(E.me, E.them, TACKLE)
  check(E.me.mon.hp == 220, "Rocky Helmet and Life Orb together: " .. E.me.mon.hp)
  E.me.mon.hp = 40
  use(E.me, E.them, TACKLE)
  check(E.me.mon.hp == 0, "Rocky Helmet can knock the attacker out")
end

local function checkDoubles(game)
  startBattle(game, true)
  check(E.st.double == true and E.State.battler(E.st, 3) ~= nil, "a double battle")
  reset(N.LIFE_ORB)
  local other = E.State.battler(E.st, 3)
  use(E.me, E.them, SURF)
  check(E.them.mon.hp < 300 and other.mon.hp < 300, "Surf hits both foes")
  check(E.me.mon.hp == 270, "Life Orb costs a tenth once, for two targets: " .. E.me.mon.hp)
  reset(N.CHOICE_SCARF)
  local seen = E.Engine.speedOf(E.me, E.st, E.ad)
  E.me.item = 0
  check(seen > E.Engine.speedOf(E.me, E.st, E.ad), "Choice Scarf counts in doubles")
  E.Bridge.finishPending("win")
end

local function run(game)
  local exports = assert(game.mods.exports.adv_items, "adv_items did not load")
  for _, row in ipairs(exports.Items.ROWS) do N[row[1]] = row[2] end
  E.Bridge, E.Battle = require("src.core.game3.battle_bridge"), require("src.core.game3.battle")
  E.Engine, E.State = require("src.core.game3.battle.engine"), require("src.core.game3.battle.state")
  E.Commands = require("src.core.game3.battle.commands")
  local session = assert(require("src.core.game3.runtime").getSession())
  local Party = require("src.core.game3.party")
  Party.giveMon(session, 150, 70)
  Party.giveMon(session, 151, 70)
  session.party[1].item, session.party[1].heldItem = N.FOCUS_SASH, N.FOCUS_SASH
  startBattle(game)
  -- 95 in the game's own data: a miss here and there would fail a check.
  local Moves = require("src.core.game3.battle.moves")
  assert(Moves.romReady())
  Moves._rom[TACKLE].accuracy = 100
  checkLock()
  checkVest()
  checkSash()
  checkHelmet()
  checkSashSwitch()
  E.Bridge.finishPending("win")
  U.wait(60)
  check(session.party[1].heldItem == N.FOCUS_SASH, "Focus Sash: back on its holder after the battle")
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
