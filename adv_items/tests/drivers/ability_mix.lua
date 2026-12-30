-- Driver: the hidden abilities with each other and with the moves that pass
-- an ability on, in a real Gen 3 battle (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/ability_mix.lua
-- Prints PASS/FAIL lines.
local K = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_items/tests/drivers/ability_kit.lua")
local E, A, check, reset, use, heard = K.E, K.A, K.check, K.reset, K.use, K.heard

local TACKLE, GROWL, SWORDS_DANCE, THUNDER_WAVE, TOXIC = 33, 45, 14, 86, 92
local SKILL_SWAP, ROLE_PLAY, TRANSFORM, OVERHEAT, SLUDGE_BOMB = 285, 272, 144, 315, 188
local FIRE, GRASS, HIDDEN_POWER, INGRAIN = 10, 12, 237, 275

local function has(battler, ability) return E.ad:abilityOf(battler) == ability end

-- The ability, wherever it is now, still does what it does.
local function checkPassing()
  use(SKILL_SWAP, { ability = A.CONTRARY, guard = A.MOXIE })
  check(has(E.me, "MOXIE") and has(E.them, "CONTRARY"), "Skill Swap swaps two of ours")
  E.Engine.resolveMove(E.me, E.them, GROWL, 1, E.ad, E.st, {})
  check(E.them.stages.attack == 1, "and CONTRARY works for its new holder")
  use(ROLE_PLAY, { guard = A.DEFIANT })
  check(has(E.me, "DEFIANT"), "Role Play copies DEFIANT")
  use(TRANSFORM, { guard = A.TECHNICIAN })
  check(has(E.me, "TECHNICIAN"), "Transform copies TECHNICIAN")
  reset({ ability = A.TRACE, guard = A.MULTISCALE })
  E.Engine.switchInEffects(E.st, E.ad, E.me, {})
  E.Abilities.runTrace(E.ad)
  check(has(E.me, "MULTISCALE"), "TRACE copies MULTISCALE")
end

local function checkContrary()
  use(SWORDS_DANCE, { ability = A.CONTRARY })
  check(E.me.stages.attack == -2, "CONTRARY: Swords Dance lowers")
  use(OVERHEAT, { ability = A.CONTRARY })
  check(E.me.stages.spAtk == 2, "CONTRARY: Overheat raises")
  use(GROWL, { ability = A.CONTRARY, guard = A.MAGIC_BOUNCE, both = true })
  check(E.me.stages.attack == 1 and E.them.stages.attack == 0, "CONTRARY: a Growl sent back raises")
  use(GROWL, { ability = A.DEFIANT, guard = A.MAGIC_BOUNCE, both = true })
  check(E.me.stages.attack == 1, "DEFIANT: a Growl sent back is a foe's")
end

local function checkBounces()
  use(GROWL, { ability = A.MAGIC_BOUNCE, guard = A.MAGIC_BOUNCE, both = true })
  check(E.me.stages.attack == -1 and E.them.stages.attack == 0, "MAGIC_BOUNCE on both sides: sent back once")
  check(not E.me.expMagicCoat and not E.them.expMagicCoat, "and nothing stays on")
  use(THUNDER_WAVE, { ability = A.INFILTRATOR, guard = A.MAGIC_BOUNCE, both = true })
  check(E.ad:status(E.me) == "PAR" and not E.ad:status(E.them), "MAGIC_BOUNCE: INFILTRATOR's Thunder Wave too")
end

local function checkInfiltrator()
  reset({ ability = A.INFILTRATOR })
  E.me.stages.accuracy, E.them.substituteHP = 6, 80
  E.Engine.resolveMove(E.me, E.them, TOXIC, 1, E.ad, E.st, {})
  check(E.ad:status(E.them) == "TOX" and E.them.substituteHP == 80, "INFILTRATOR: Toxic behind a Substitute")
  E.Engine.resolveMove(E.me, E.them, TACKLE, 1, E.ad, E.st, {})
  check(E.them.mon.hp < 998 and E.them.substituteHP == 80, "and Tackle")
end

local function checkItems()
  use(SLUDGE_BOMB, { ability = A.SHEER_FORCE, item = E.items.LIFE_ORB }, K.lowest)
  check(E.me.mon.hp == 300 and not E.ad:status(E.them), "SHEER_FORCE: no poison and no Life Orb cost")
  use(TACKLE, { ability = A.SHEER_FORCE, item = E.items.LIFE_ORB })
  check(E.me.mon.hp == 270, "a move with no added effect pays it")
  use(TACKLE, { ability = A.MAGIC_GUARD, item = E.items.LIFE_ORB, theirItem = E.items.ROCKY_HELMET })
  check(E.me.mon.hp == 300, "MAGIC_GUARD: neither Life Orb nor Rocky Helmet")
end

local function checkSpores()
  local function touch(ability)
    use(TACKLE, { ability = ability, guard = A.EFFECT_SPORE }, function(low, high)
      return high == 3 and 1 or low
    end)
    return E.ad:status(E.me)
  end
  check(touch(K.PLAIN) ~= nil, "EFFECT_SPORE on anybody")
  check(touch(A.OVERCOAT) == nil, "OVERCOAT: not Effect Spore")
end

-- A foe whose Hidden Power is of a type or another.
local function checkHiddenPower()
  local mon, original = E.them.mon, E.Damage.hiddenPower
  local function comeIn(kind)
    reset({ ability = A.ANTICIPATION, mine = GRASS })
    for slot = 1, 4 do mon.moves[slot] = slot == 1 and HIDDEN_POWER or INGRAIN end
    E.Damage.hiddenPower = function() return 70, kind end
    E.Engine.switchInEffects(E.st, E.ad, E.me, {})
    E.Damage.hiddenPower = original
    return heard("shuddered")
  end
  check(comeIn(FIRE), "ANTICIPATION: Hidden Power of Fire on a Grass type")
  check(not comeIn(GRASS), "and not of Grass")
end

-- Lines that Ruby and Sapphire have under another name.
local function checkWords()
  local RomText = require("src.core.game3.rom_text")
  local text = require("src.core.game3.battle.prize").payDayMessage("ADV", 250)
  check(text:find("ADV", 1, true) and text:find("250", 1, true), "Pay Day's line: " .. text:gsub("\n", " "))
  for flavor = 0, 4 do
    local said = RomText.at("gPokeblockWasTooXStringTable", flavor)
    check(tostring(said):find("too", 1, true), "a Berry's flavor: " .. tostring(said))
  end
end

return K.driver({ checkPassing, checkContrary, checkBounces, checkInfiltrator, checkItems, checkSpores,
  checkHiddenPower, checkWords })
