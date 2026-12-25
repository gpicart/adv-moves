-- Driver: the modern held items in a real Gen 3 battle (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/items.lua
-- The records in the game's item data; each item's number through the
-- engine's own damage, turn order and moves; ITEM DATA on and off.  Prints
-- PASS/FAIL lines.  Rounding: the engine drops fractions at several steps,
-- so a multiplied hit may land up to 2 from the plain product.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local fails, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end
local function near(got, want, msg)
  check(math.abs(got - want) <= 2, ("%s: %s, expected %s"):format(msg, got, want))
end

local CRUNCH, FLAMETHROWER, SHADOW_BALL, MOONLIGHT, DRAGON_RAGE = 242, 53, 247, 236, 82
local SURF, TACKLE, SPLASH = 57, 33, 150
local E = {}   -- the engine's modules and the battle

local function checkRecords(Items)
  local Data, G3 = require("src.core.game3.items_data"), require("src.mods.Gen3Compat")
  for _, row in ipairs(Items.ROWS) do
    local info = Data.info(row[2])
    check(info and info.name == row[3] and info.price == row[4] and info.pocket == "ITEMS", row[1] .. " is an item")
    check(G3.itemName(row[2]) == row[1] and G3.itemId(row[1]) == row[2], row[1] .. " by name and by number")
  end
end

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
  E.Moves, E.Held = require("src.core.game3.battle.moves"), require("src.core.game3.battle.held_items")
  E.st, E.ad = Battle.getState(), Battle._adapter
  E.me, E.them = E.st.player, E.st.enemy
  local a, d = E.me.mon, E.them.mon
  a.attack, a.spAtk, a.maxHp, a.hp = 300, 300, 300, 300
  d.defense, d.spDef, d.maxHp, d.hp = 100, 100, 999, 999
  E.me.type1, E.me.type2, E.them.type1, E.them.type2 = 0, 0, 11, 11
end

local function hit(move, mine, theirs)
  E.me.item, E.them.item, E.me.stages, E.them.stages = mine or 0, theirs or 0, {}, {}
  E.them.mon.defense, E.them.mon.spDef = 100, 100
  return (E.Damage.calc(E.me, E.them, E.Moves.get(move), { forceCrit = false, forceRoll = 100, noRandom = true,
    rng = function() return 100 end, adapter = E.ad, st = E.st }))
end

-- With Advance Split Crunch is physical and Shadow Ball special; by type it
-- is the other way round.
local function checkCategories(N, split)
  local physical, special = split and CRUNCH or SHADOW_BALL, split and SHADOW_BALL or CRUNCH
  local how = split and " (by the split)" or " (by type)"
  local hard, soft = hit(physical), hit(special)
  near(hit(physical, N.MUSCLE_BAND), hard * 1.1, "Muscle Band, a physical move" .. how)
  near(hit(special, N.WISE_GLASSES), soft * 1.1, "Wise Glasses, a special move" .. how)
  check(hit(special, N.MUSCLE_BAND) == soft, "Muscle Band does nothing for a special move" .. how)
  near(hit(special, N.CHOICE_SPECS), soft * 1.5, "Choice Specs, a special move" .. how)
  check(hit(physical, N.CHOICE_SPECS) == hard, "Choice Specs does nothing for a physical move" .. how)
  near(hit(physical, 0, N.ASSAULT_VEST), hard, "Assault Vest, a physical move" .. how)
  near(hit(special, 0, N.ASSAULT_VEST), soft / 1.5, "Assault Vest, a special move" .. how)
end

local function checkPower(N)
  local crunch, flame = hit(CRUNCH), hit(FLAMETHROWER)
  near(hit(CRUNCH, N.LIFE_ORB), crunch * 1.3, "Life Orb, Crunch")
  check(hit(FLAMETHROWER, N.EXPERT_BELT) == flame, "Expert Belt, not very effective or neutral")
  check(hit(DRAGON_RAGE, N.LIFE_ORB) == 40, "Dragon Rage stays at 40")
  E.them.type1, E.them.type2 = 14, 14
  local super = hit(CRUNCH)
  near(hit(CRUNCH, N.EXPERT_BELT), super * 1.2, "Expert Belt, super effective")
  E.them.type1, E.them.type2 = 11, 11
  local species = E.them.species
  E.them.species = 113  -- Chansey evolves in every Gen 3 game
  near(hit(CRUNCH, 0, N.EVIOLITE), crunch / 1.5, "Eviolite, Chansey")
  E.them.species = 242
  check(hit(CRUNCH, 0, N.EVIOLITE) == crunch, "Eviolite, Blissey")
  E.them.species = species
end

local function use(move, item, hp)
  E.me.item, E.them.item, E.me.stages, E.them.stages = item, 0, {}, {}
  E.me.mon.hp, E.them.mon.hp, E.them.mon.defense, E.them.mon.spDef = hp or 300, 999, 999, 999
  E.me.choicedMove = nil
  local out = {}
  E.Engine.resolveMove(E.me, E.them, move, 1, E.ad, E.st, out)
  if os.getenv("ADV_DEBUG") then print("DEBUG", move, item, E.me.mon.hp, E.them.mon.hp) end
  return E.me.mon.hp, 999 - E.them.mon.hp
end

local function checkLifeOrb(N)
  local hp, dealt = use(SURF, N.LIFE_ORB)
  check(dealt > 0 and hp == 270, ("Life Orb costs a tenth: %d HP left of 300, %d dealt"):format(hp, dealt))
  check(use(SURF, 0) == 300, "no cost without it")
  check(use(SPLASH, N.LIFE_ORB) == 300, "a status move costs nothing")
  hp, dealt = use(DRAGON_RAGE, N.LIFE_ORB)
  check(hp == 270 or dealt == 0, "fixed damage costs it too")
  E.them.substituteHP = 50
  check(use(SURF, N.LIFE_ORB) == 270, "so does a hit on a Substitute")
  E.them.substituteHP = nil
end

local function checkScarf(N)
  local mine, theirs = E.me.mon, E.them.mon
  mine.speed, theirs.speed = 100, 140
  local function first(item, move)
    E.me.item, E.them.item, E.me.stages, E.them.stages = item, 0, {}, {}
    local plan = E.Engine.planTurnFromActions(E.st, E.ad,
      { kind = "move", move = move, slot = 1 }, { kind = "move", move = TACKLE, slot = 1 })
    return plan[1].user == E.me
  end
  check(not first(0, TACKLE), "slower without the Scarf")
  check(first(N.CHOICE_SCARF, TACKLE), "faster with it: 100 x1.5 against 140")
  check(mine.speed == 100, "and the stat is back to 100")
  E.me.item = N.CHOICE_SCARF
  local scarf = E.Engine.speedOf(E.me, E.st, E.ad)
  E.me.item = 0
  near(scarf, E.Engine.speedOf(E.me, E.st, E.ad) * 1.5, "speedOf, which the AI asks")
end

local function sitrus(maxHp)
  E.me.item, E.me.mon.maxHp, E.me.mon.hp = 142, maxHp, 10
  E.Held.normal(E.ad, E.me)
  return E.me.mon.hp - 10
end

local function checkItemData(options, fairy)
  local BLACKGLASSES, SEA_INCENSE = 206, 220
  local crunch, surf = hit(CRUNCH), hit(SURF)
  near(hit(CRUNCH, BLACKGLASSES), crunch * 1.2, "BlackGlasses gives 20%")
  near(hit(SURF, SEA_INCENSE), surf * 1.2, "Sea Incense gives 20%")
  check(sitrus(300) == 75, "a held Sitrus Berry heals a quarter")
  options.itemdata = "original"
  near(hit(CRUNCH, BLACKGLASSES), crunch * 1.1, "ORIGINAL: 10%")
  near(hit(SURF, SEA_INCENSE), surf * 1.05, "ORIGINAL: Sea Incense 5%")
  check(sitrus(300) == 30, "ORIGINAL: 30 HP")
  options.itemdata = nil
  if fairy then
    local move = E.Moves.get(MOONLIGHT)
    move.power, move.effect = 80, 0
    E.them.mon.defense, E.them.mon.spDef = 100, 100
    local function pink(item)
      E.me.item = item
      return E.Damage.base(E.me, E.them, move, { adapter = E.ad, st = E.st })
    end
    near(pink(710), pink(0) * 1.2, "Fairy Feather, a Fairy move")
  end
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
    local N = {}
    for _, row in ipairs(exports.Items.ROWS) do N[row[1]] = row[2] end
    game.mods.modOptions.adv_items = game.mods.modOptions.adv_items or {}
    checkRecords(exports.Items)
    startBattle(game)
    checkCategories(N, game.mods.exports.adv_split ~= nil)
    checkPower(N)
    checkLifeOrb(N)
    checkScarf(N)
    checkItemData(game.mods.modOptions.adv_items, game.mods.exports.adv_fairy)
    E.Bridge.finishPending("win")
  end)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
