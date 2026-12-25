-- Toxic Spikes, as in the later games.
--
--   * The move lays a layer on the foe's side, up to two; a third fails.
--     The layers stay until the battle ends, Rapid Spin blows them away or
--     a Poison type absorbs them.
--   * A Pokemon that comes in on its side is poisoned by one layer and
--     badly poisoned by two.  Flying types and Levitate pass over them; a
--     Poison type on the ground takes them all away; a Steel type, one with
--     a status, Immunity, a Substitute (Baton Pass) and Safeguard are left
--     alone, with no text.
--   * The trainer AI does not lay a third layer, nor any when nobody is
--     left to come in on them.
--
-- The layers are a field of the engine's own side of the battle, so a new
-- battle starts with none.
local ToxicSpikes = {}

ToxicSpikes.MAX_LAYERS = 2
local FIELD = "advToxicSpikes"
local TAG = "adv_movesets.toxicspikes"

local function engine(name) return require("src.core.game3.battle." .. name) end

function ToxicSpikes.layers(side) return side and side[FIELD] or 0 end

-- The move's rule (Rules.lua's `status`).
function ToxicSpikes.lay(M)
  local side = M.adapter:foeSide(M.user)
  local count = ToxicSpikes.layers(side)
  if not side or count >= ToxicSpikes.MAX_LAYERS then return "fail" end
  M:attackAnimation()
  side[FIELD] = count + 1
  local whose = M.user.side == "player" and "the foe's" or "your"
  M.adapter:say("Poison spikes were scattered\naround " .. whose .. " side!")
end

local function onTheGround(ad, battler)
  return not ad:hasType(battler, engine("types").ID.FLYING) and ad:abilityOf(battler) ~= "LEVITATE"
end

-- What the layers do to a Pokemon that comes in on them.
function ToxicSpikes.comeIn(ad, battler)
  local side = ad:ownSide(battler)
  local count = ToxicSpikes.layers(side)
  if count == 0 or ad:isFainted(battler) or not onTheGround(ad, battler) then return end
  if ad:hasType(battler, engine("types").ID.POISON) then
    side[FIELD] = nil
    ad:say(ad:displayName(battler) .. " absorbed\nthe poison spikes!")
    return
  end
  local status = count >= 2 and "TOX" or "PSN"
  if (battler.substituteHP or 0) > 0 or not ad:applyStatus(battler, status) then return end
  ad:statusAnim(battler, status)
  ad:sayText(engine("effects.secondary").STATUS_MSG[status], { eff = battler })
end

-- After a Rapid Spin that hit.
function ToxicSpikes.blowAway(M)
  local side = M.adapter:ownSide(M.user)
  if ToxicSpikes.layers(side) == 0 then return false end
  side[FIELD] = nil
  M.adapter:say(M.adapter:displayName(M.user) .. " blew away\nthe poison spikes!")
  return true
end

-- Whether laying them now would do nothing, for the AI.
function ToxicSpikes.useless(st, target)
  local side = target.side == "player" and st.playerSide or st.enemySide
  return ToxicSpikes.layers(side) >= ToxicSpikes.MAX_LAYERS
    or #engine("engine").switchCandidates(st, target.side) == 0
end

local function installAi(env)
  env.Patch.wrap(env.ModBattle, "applyLayers", TAG, function(original, st, user, target, rng, scores, bad)
    original(st, user, target, rng, scores, bad)
    local number = env.numberOf("TOXIC_SPIKES")
    for slot = 1, 4 do
      local move = user.mon and user.mon.moves and user.mon.moves[slot]
      if move and env.numberOf(move) == number and scores[slot] and ToxicSpikes.useless(st, target) then
        scores[slot] = scores[slot] - 10
      end
    end
  end)
end

function ToxicSpikes.install(env)
  env.Patch.wrap(engine("engine"), "switchInEffects", TAG, function(original, st, ad, battler, opts)
    if ad and battler and opts and opts.spikes and not (st and st.over) then ToxicSpikes.comeIn(ad, battler) end
    return original(st, ad, battler, opts)
  end)
  env.Patch.wrap(engine("effects.secondary"), "set", TAG, function(original, M, effect, ...)
    local did = original(M, effect, ...)
    if effect == "RAPIDSPIN" then did = ToxicSpikes.blowAway(M) or did end
    return did
  end)
  installAi(env)
end

return ToxicSpikes
