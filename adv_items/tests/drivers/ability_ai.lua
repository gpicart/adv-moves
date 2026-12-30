-- Driver: what the trainer AI learns of the later abilities, in a real Gen 3
-- battle (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/ability_ai.lua
-- A trainer's Pokemon with one move the ability stops and a poor one: which
-- it picks before the ability has shown itself, and after.  Prints PASS/FAIL
-- lines.
local K = dofile(os.getenv("ADV_MODS_ROOT") .. "/adv_items/tests/drivers/ability_kit.lua")
local E, A = K.E, K.A

local TACKLE, GROWL, SURF, RAZOR_LEAF, SLEEP_POWDER, TAIL_WHIP = 33, 45, 57, 75, 79, 39
local CHECK_BAD_MOVE, ROCK = 1, 5

-- The scores a trainer that throws out useless moves gives its moves.
local function scores(move)
  local mon = E.them.mon
  mon.moves, mon.pp = { move, TACKLE, TACKLE, TACKLE }, { 20, 20, 20, 20 }
  local act = require("src.core.game3.battle.ai").chooseMove(E.st, { adapter = E.ad, aiFlags = CHECK_BAD_MOVE })
  return act.scores[1], act.scores[2], act
end

local CASES = {
  { "SAP_SIPPER", RAZOR_LEAF, "Razor Leaf" }, { "STORM_DRAIN", SURF, "Surf" }, { "DRY_SKIN", SURF, "Surf" },
  { "OVERCOAT", SLEEP_POWDER, "Sleep Powder" }, { "MAGIC_BOUNCE", GROWL, "Growl" }, { "CONTRARY", GROWL, "Growl" },
  { "DEFIANT", GROWL, "Growl" }, { "BIG_PECKS", TAIL_WHIP, "Tail Whip" },
}

local function learns()
  for _, case in ipairs(CASES) do
    local ability, move, name = A[case[1]], case[2], case[3]
    E.st.advSeen = nil
    K.reset({ ability = ability, mine = ROCK })
    K.check(scores(move) == 100, ("%s before %s shows itself: %s"):format(name, case[1], tostring(scores(move))))
    K.use(move, { by = true, ability = ability, mine = ROCK })
    K.reset({ ability = ability, mine = ROCK })
    local useless, other, act = scores(move)
    K.check(useless == 90 and other == 100 and act.move == TACKLE,
      ("and after: %s, so it picks another"):format(useless))
    E.me.ability = K.PLAIN
    K.check(scores(move) == 100, "with another ability it is worth trying again")
  end
end

return K.driver({ learns })
