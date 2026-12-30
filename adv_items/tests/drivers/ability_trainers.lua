-- Driver: trainers' Pokemon with an ability of the later games, given by
-- exports.abilities.give as another mod does, in real Gen 3 battles
-- (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/ability_trainers.lua
-- Everyone in the team that can have one gets it; the battle's Pokemon, the
-- one that comes in later and both of a double battle must have it out, and
-- the rest their own.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")
local K = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_items/tests/drivers/ability_kit.lua")
local Trainers, State, Pokemon, Battle, Bridge

local NAMES = {}

-- A team with some that can have one: the ability's number by place, 0 for none.
local function given(foe, abilities)
  local want, some = {}, 0
  for i, row in ipairs(foe.party) do
    want[i] = 0
    local name = next(abilities.later(row.species))
    if name then
      K.check(abilities.give(row, row.species, name), "given " .. name)
      want[i], some = NAMES[name], some + 1
    end
  end
  return want, some
end

local function pick(abilities)
  for id = 1, 700 do
    local foe = Trainers.foeFromId(id)
    if foe and foe.party and #foe.party >= 3 and next(abilities.later(foe.party[1].species)) then
      local want, some = given(foe, abilities)
      if some >= 2 then return foe, want end
    end
  end
end

local function abilityOf(want, i, foe)
  return want[i] ~= 0 and want[i]
    or Pokemon.abilityId(foe.party[i].species, Battle.getState().foeParty[i].personality or 0)
end

local function fight(game, double, foe, want)
  local label = double and "double: " or "single: "
  assert(Bridge.start(nil, game, foe, { headless = true, autoFight = false, fade = false, double = double }))
  local st = Battle.getState()
  K.check(st.enemy.ability == abilityOf(want, 1, foe), label .. "the first has " .. tostring(st.enemy.ability))
  if double then
    local second = State.battler(st, 3)
    K.check(second.ability == abilityOf(want, second.partyIndex, foe), label .. "and its partner")
  end
  for i = 2, #foe.party do
    local battler = State.makeBattler(st.foeParty[i], "enemy", { partyIndex = i, st = st })
    K.check(battler.ability == abilityOf(want, i, foe), label .. "number " .. i .. " has its own on coming in")
  end
  K.check(st.player.mon.advHidden == nil and st.player.ability < 1000, label .. "the player's as ever")
  Bridge.finishPending("win")
  U.wait(60)
end

local function run(game)
  Trainers, Bridge = require("src.core.game3.scripting.trainers"), require("src.core.game3.battle_bridge")
  Battle, State = require("src.core.game3.battle"), require("src.core.game3.battle.state")
  Pokemon = require("src.core.game3.pokemon")
  for number, key in pairs(require("src.core.game3.battle.adapter").ABILITY_BY_ID) do NAMES[key] = number end
  local Party, session = require("src.core.game3.party"), require("src.core.game3.runtime").getSession()
  for _ = 1, 2 do Party.giveMon(assert(session), 150, 70) end
  local abilities = game.mods.exports.adv_items.abilities
  local foe, want = pick(abilities)
  fight(game, false, foe, want)
  fight(game, true, foe, want)
  local plain = Trainers.foeFromId(foe.trainerId)
  fight(game, false, plain, { 0, 0, 0, 0, 0, 0 })
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  local ok, err = pcall(run, game)
  if not ok then K.check(false, "driver error: " .. tostring(err)) end
  print(("%s: %d/%d checks passed"):format(K.version, K.checks - K.fails, K.checks))
  love.event.quit(K.fails == 0 and 0 or 1)
end
