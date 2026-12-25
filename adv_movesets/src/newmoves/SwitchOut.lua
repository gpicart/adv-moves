-- The switch after a hit of U-turn and Volt Switch: the user goes back
-- once its move is over (contact abilities, Shell Bell and the target's
-- faint come first) and another of its side comes in with nothing of its
-- stages.  Trapping moves and abilities do not hold it, as in the later
-- games.  It does not go back after a miss, if it fainted, with nobody
-- else able to battle, or when the hit ended the battle; nor does a wild
-- Pokemon, which has no one to go back to.
--
-- The player picks who comes in on the screen of Baton Pass, a trainer's
-- choice is the engine's.
local SwitchOut = {}

local function engine() return require("src.core.game3.battle.engine") end

local function positionOf(M) return M.st.double and M.user.id or M.user.side end

local function foesLeft(M)
  for _, b in ipairs(M.adapter:activeBattlers()) do
    if b.side ~= M.user.side and not M.adapter:isFainted(b) then return true end
  end
  local foe = M.user.side == "player" and "enemy" or "player"
  return #engine().switchCandidates(M.st, M.st.double and M.target.id or foe) > 0
end

-- Who may come in, or nil if the user stays.
function SwitchOut.candidates(M)
  if M.noEffect or (M.hitsLanded or 0) == 0 or M.adapter:isFainted(M.user) or not foesLeft(M) then return nil end
  local list = engine().switchCandidates(M.st, positionOf(M))
  return #list > 0 and list or nil
end

local function pick(M, candidates)
  local st, user, slot = M.st, M.user, nil
  if st.interactiveChoices and coroutine.running() and (st.link or user.side == "player") then
    slot = tonumber(coroutine.yield({ kind = "baton_pass", side = user.side, battler = user.id,
      candidates = candidates }))
  elseif user.side == "enemy" then
    slot = engine().mostSuitableMon(st, M.adapter, st.double and user.id or "enemy")
  end
  for _, candidate in ipairs(candidates) do
    if candidate == slot then return slot end
  end
  return candidates[1]
end

local function say(M, id, fill)
  local BattleText = require("src.core.game3.battle.battle_text")
  local text = BattleText.get(id, fill)
  M.adapter:pushEvent({ kind = "msg", text = text, wait = 0, id = (BattleText.key(id, fill)) })
  M.adapter._say(text)
end

-- The foes this hit knocked out give their experience to those who fought
-- them, not to the one who comes in now.
local function keepParticipants(M, change)
  local kept = {}
  for id = 0, 3 do
    local b = require("src.core.game3.battle.state").battler(M.st, id)
    if b and b.participants and M.adapter:isFainted(b) then
      kept[b] = {}
      for slot in pairs(b.participants) do kept[b][slot] = true end
    end
  end
  local result = change()
  for b, participants in pairs(kept) do b.participants = participants end
  return result
end

function SwitchOut.run(M)
  local candidates = SwitchOut.candidates(M)
  if not candidates then return end
  local BattleText = require("src.core.game3.battle.battle_text")
  local fillIn = require("src.core.game3.battle.switch_seq").switchInFill
  local slot = pick(M, candidates)
  say(M, BattleText.RETURNMON, fillIn(M.st, M.user))
  local fresh = keepParticipants(M, function()
    return engine().performSwitch(M.st, M.adapter, positionOf(M), slot, { reason = "baton_pass" })
  end)
  if not fresh then return end
  M.user = fresh
  say(M, BattleText.SWITCHINMON, fillIn(M.st, fresh))
  engine().switchInEffects(M.st, M.adapter, fresh, { spikes = true, deferIntimidate = true })
end

-- After the last of the move's own steps.  id: the move's.
function SwitchOut.install(env, load, id)
  local number = load("newmoves.Ids").NUMBER[id]
  env.Patch.wrap(engine(), "moveEndBookkeeping", "adv_movesets." .. id, function(original, M, ...)
    original(M, ...)
    if M.mnum == number then SwitchOut.run(M) end
  end)
end

return SwitchOut
