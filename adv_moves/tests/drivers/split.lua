-- Driver: the split in a real Gen 3 battle (tools/driver.sh).
--   VERSION=emerald|firered|leafgreen tools/driver.sh adv_moves/tests/drivers/split.lua
-- A new game, a trainer battle started headless, then the engine's own
-- damage and move code with the player's Pokemon: a Dark move (Crunch) uses
-- Attack and is recorded as a physical hit, a Ghost move (Shadow Ball) uses
-- Sp. Atk and is recorded as special; the SPLIT option off gives the type
-- rule back.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

return function(game)
  local version = os.getenv("ADV_DRIVER_VERSION") or "?"
  local fails, checks = 0, 0
  local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 end
    print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
    return cond
  end
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(220)

  local ok, err = pcall(function()
    local Runtime = require("src.core.game3.runtime")
    local Party = require("src.core.game3.party")
    local Trainers = require("src.core.game3.scripting.trainers")
    local Bridge = require("src.core.game3.battle_bridge")
    local Battle = require("src.core.game3.battle")
    local Damage = require("src.core.game3.battle.damage")
    local Engine = require("src.core.game3.battle.engine")
    local Moves = require("src.core.game3.battle.moves")
    local exports = game.mods and game.mods.exports and game.mods.exports.adv_moves
    check(exports ~= nil, "adv_moves loaded")
    local session = assert(Runtime.getSession())
    Party.giveMon(session, 150, 70)  -- Mewtwo: any species will do
    -- The first trainer of the game data, whoever that is.
    local foe
    for id = 1, 50 do
      foe = Trainers.foeFromId(id)
      if foe and foe.party and #foe.party > 0 then break end
    end
    assert(foe, "no trainer to fight")
    assert(Bridge.start(nil, game, foe, { headless = true, autoFight = false, fade = false }))
    local st, ad = Battle.getState(), Battle._adapter
    local me, them = st.player, st.enemy
    -- A lopsided attacker: Attack 300, Sp. Atk 30.
    local m = me.mon or me
    m.attack, m.spAtk = 300, 30
    me.type1, me.type2 = 14, 14    -- Psychic: no STAB on the moves below
    them.type1, them.type2 = 11, 11  -- Water: neutral to all of them
    local function estimate(num)
      return Damage.calc(me, them, Moves.get(num), { forceCrit = false, forceRoll = 100, noRandom = true,
        rng = function() return 100 end, adapter = ad, st = st })
    end
    local CRUNCH, SHADOW_BALL, FLAMETHROWER = 242, 247, 53
    check(Moves.get(CRUNCH).category == "physical", "Crunch's row says physical")
    check(Moves.get(SHADOW_BALL).category == "special", "Shadow Ball's row says special")
    check(exports.category(CRUNCH) == "physical" and exports.category(SHADOW_BALL) == "special",
      "export answers the split")
    local crunchOn, shadowOn, flameOn = estimate(CRUNCH), estimate(SHADOW_BALL), estimate(FLAMETHROWER)

    -- The real move, start to end, through the engine's resolveMove.
    local function use(num)
      them.lastPhysicalDamageTaken, them.lastSpecialDamageTaken = nil, nil
      them.mon.hp = ad:maxHp(them)            -- full HP, and a weak hit:
      local a, sa = m.attack, m.spAtk         -- only the record matters here
      local d, sd = them.mon.defense, them.mon.spDef
      m.attack, m.spAtk, them.mon.defense, them.mon.spDef = 5, 5, 999, 999
      them.stages = {}                        -- Crunch may lower Sp. Def
      local out = {}
      Engine.resolveMove(me, them, num, 1, ad, st, out)
      m.attack, m.spAtk, them.mon.defense, them.mon.spDef = a, sa, d, sd
      if os.getenv("ADV_DEBUG") then print("DEBUG", num, ad:hp(them), table.concat(out, " | ")) end
      return them.lastPhysicalDamageTaken, them.lastSpecialDamageTaken
    end
    local phys, spec = use(CRUNCH)
    check(phys ~= nil and spec == nil, "Crunch's hit is physical (Counter answers it): " .. tostring(phys))
    phys, spec = use(SHADOW_BALL)
    check(spec ~= nil and phys == nil, "Shadow Ball's hit is special (Mirror Coat answers it): " .. tostring(spec))

    -- SPLIT off: the type rule again.
    game.mods.modOptions.adv_moves = game.mods.modOptions.adv_moves or {}
    local opts = game.mods.modOptions.adv_moves
    opts.split = false
    check(not exports.enabled(), "SPLIT off")
    them.stages = {}
    local crunchOff, shadowOff, flameOff = estimate(CRUNCH), estimate(SHADOW_BALL), estimate(FLAMETHROWER)
    check(crunchOn > crunchOff, ("Crunch hits with Attack: %d with the split, %d without"):format(crunchOn, crunchOff))
    check(shadowOn < shadowOff,
      ("Shadow Ball hits with Sp. Atk: %d with the split, %d without"):format(shadowOn, shadowOff))
    check(flameOn == flameOff, ("Flamethrower is the same: %d"):format(flameOn))
    phys, spec = use(CRUNCH)
    check(spec ~= nil and phys == nil, "SPLIT off: Crunch's hit is special again")
    opts.split = nil
    Bridge.finishPending("win")
  end)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
