-- The checks U-turn and Volt Switch share (src/newmoves/SwitchOut.lua), for
-- their types' files: run(t, id).  It leaves the battle as it found it.
local ROSTER = { 25, 16 }  -- who waits on the bench: Pikachu, Pidgey

local function withBench(t, side, fn)
  local Engine = require("src.core.game3.battle.engine")
  local Party = require("src.core.game3.party")
  local session = require("src.core.game3.runtime").getSession()
  local party = side == "player" and t.st.playerParty or t.st.foeParty
  local spare, first = { party = {} }, t.st[side].partyIndex
  for k, v in pairs(session) do if spare[k] == nil then spare[k] = v end end
  for _, species in ipairs(ROSTER) do Party.giveMon(spare, species, 50) end
  local size = #party
  for _, mon in ipairs(spare.party) do party[#party + 1] = mon end
  local ok, err = pcall(fn, party)
  party[first].hp = party[first].maxHp
  Engine.performSwitch(t.st, t.ad, side, first, {})
  for i = #party, size + 1, -1 do party[i] = nil end
  t.me, t.them = t.st.player, t.st.enemy
  t.plain()
  if not ok then error(err, 0) end
end

-- Slot 1 back on the field if the last use took it out.
local function goBack(t)
  if t.st.player.partyIndex ~= 1 then
    require("src.core.game3.battle.engine").performSwitch(t.st, t.ad, "player", 1, {})
  end
  t.me = t.st.player
  t.plain()
end

-- One use from slot 1: the slot on the field after it.
local function use(t, id, opts)
  goBack(t)
  t.use(id, opts)
  return t.st.player.partyIndex
end

local function player(t, id)
  t.check(use(t, id) == 2 and t.damage > 0, "hits, then the next of the party comes in")
  local text = table.concat(t.lines, " ")
  t.check(text:find("PIKACHU", 1, true), "says who comes in: " .. text)
  t.check(t.st.player.stages.attack == 0, "with its own stages")
  t.check(use(t, id, { accuracy = 0 }) == 1, "stays on a miss")
  t.them.substituteHP = 200
  t.check(use(t, id) == 2, "a Substitute does not stop it")
  t.them.substituteHP = nil
  t.them.type1, t.them.type2 = t.TYPE.WATER, nil
end

local function knockOut(t, id)
  local spare = t.st.foeParty[1]
  t.st.foeParty[#t.st.foeParty + 1] = setmetatable({ hp = 50 }, { __index = spare })
  goBack(t)
  t.them.participants = { [1] = true }
  local slot = use(t, id, { hp = 1 })
  t.check(slot == 2 and t.fainted(t.them), "comes back after a knock-out")
  t.check(t.them.participants[1] and not t.them.participants[2], "whose experience is the user's alone")
  t.st.foeParty[#t.st.foeParty] = nil
  local saved = {}
  for i = 2, #t.st.foeParty do saved[i], t.st.foeParty[i] = t.st.foeParty[i], nil end
  t.check(use(t, id, { hp = 1 }) == 1, "but not when that ends the battle")
  for i, mon in pairs(saved) do t.st.foeParty[i] = mon end
end

-- The choice screen's request, answered with the third of the party.
local function choice(t, id)
  use(t, id, { accuracy = 0 })
  local Engine = require("src.core.game3.battle.engine")
  local Moves = require("src.core.game3.battle.moves")
  t.st.interactiveChoices = true
  local out = Engine.resolveMove(t.me, t.them, Moves.numForName(id), nil, t.ad, t.st, {})
  local request = out.pendingChoice
  t.check(request and request.kind == "baton_pass" and #request.candidates == 2, "asks the player who comes in")
  t.check(t.st.player.partyIndex == 1, "and waits for the answer")
  if request then Engine.resumeChoice(t.st, t.ad, 3) end
  t.st.interactiveChoices = nil
  t.check(t.st.player.partyIndex == 3, "the one picked comes in")
end

return function(t, id)
  withBench(t, "player", function()
    player(t, id)
    knockOut(t, id)
    choice(t, id)
  end)
  withBench(t, "enemy", function()
    t.use(id, { by = "them" })
    t.check(t.st.enemy.partyIndex ~= 1, "a trainer's Pokemon switches too")
  end)
  t.types(t.them, t.TYPE.WATER)  -- its own again after the switch: Emerald's is part Ground
  t.use(id)
  t.check(t.st.player.partyIndex == 1 and t.damage > 0, "with nobody else, it only hits")
end
