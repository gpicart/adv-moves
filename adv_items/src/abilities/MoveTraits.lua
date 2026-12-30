-- What the hidden abilities ask about a move that the engine does not say:
-- is it a punch, does it add an effect, does it hurt its user.  By number:
-- the games' 354, and Advance Movesets' from 355 on
-- (adv_movesets/src/newmoves/Ids.lua).
local MoveTraits = {}

local function set(list)
  local out = {}
  for _, value in ipairs(list) do out[value] = true end
  return out
end

MoveTraits.STRUGGLE, MoveTraits.FUTURE_SIGHT = 165, 148  -- a move, an effect

local PUNCHES = set({
  4, 5, 7, 8, 9,       -- Comet, Mega, Fire, Ice and ThunderPunch
  146, 183, 223, 264,  -- Dizzy, Mach, Dynamic and Focus Punch
  309, 325, 327,       -- Meteor Mash, Shadow Punch, Sky Uppercut
  367, 374,            -- Drain Punch, Bullet Punch
})

-- The engine's effects (effect_ids.lua) that Sheer Force trades for power:
-- a status, a flinch, a stage lowered on the target or raised on the user.
-- What hurts or slows the user (Overheat, Superpower, a recoil, a turn of
-- rest) and what is no added effect in the later games (Thief, Knock Off,
-- Pay Day, Wrap, Brick Break) stay as they are.
local ADDED = set({
  2, 4, 5, 6, 125, 152, 200, 202, 209,  -- poison, burn, freeze, paralysis
  31, 75, 92, 146, 150, 158,            -- a flinch
  36, 76, 77, 197,                      -- Tri Attack, confusion, Twineedle, Secret Power
  68, 69, 70, 71, 72, 73, 74,           -- a stage of the target's down
  138, 139, 140,                        -- a stage of the user's up
})
local ADDED_MOVES = set({ 340, 401 })   -- Bounce, Flame Charge

local RECOIL = set({ 45, 48, 198 })     -- a crash, Take Down, Double-Edge
local RECOIL_MOVES = set({ 403 })       -- Flare Blitz

-- PoisonPowder, Stun Spore, Sleep Powder, Spore, Cotton Spore.
local POWDERS = set({ 77, 78, 79, 147, 178 })
-- The effects whose whole point is a status: sleep, bad poison, poison,
-- paralysis, a burn and Yawn.
local STATUS = set({ 1, 33, 66, 67, 167, 187 })
MoveTraits.REST = 37

local function number(move) return tonumber(move.numId) or -1 end
local function effect(move) return tonumber(move.effect) or -1 end

function MoveTraits.punch(move) return PUNCHES[number(move)] == true end

function MoveTraits.added(move)
  return ADDED[effect(move)] == true or ADDED_MOVES[number(move)] == true
end

function MoveTraits.recoil(move)
  if number(move) == MoveTraits.STRUGGLE then return false end
  return RECOIL[effect(move)] == true or RECOIL_MOVES[number(move)] == true
end

-- What Magic Bounce sends back and Gen 3's Magic Coat does not see: Roar,
-- Whirlwind, Disable, Kinesis, Spite, Spikes, Foresight, Encore, Torment,
-- Taunt, Odor Sleuth, and our Toxic Spikes.
local BOUNCED = set({ 18, 46, 50, 134, 180, 191, 193, 227, 259, 269, 316, 428 })
local COAT = 4  -- the engine's flag for the ones it does

-- The move's flags with that one on, or nil if nobody sends it back.
function MoveTraits.seenByCoat(move)
  local flags = tonumber(move.flags) or 0
  if math.floor(flags / COAT) % 2 == 1 then return flags end
  return BOUNCED[number(move)] and flags + COAT or nil
end

function MoveTraits.powder(move) return POWDERS[number(move)] == true end
function MoveTraits.givesStatus(move) return STATUS[effect(move)] == true end
function MoveTraits.rests(move) return effect(move) == MoveTraits.REST end
function MoveTraits.isStatus(move) return (tonumber(move.power) or 0) == 0 end

-- Aimed at another Pokemon, not at the field nor at its user's side.
function MoveTraits.aimed(move)
  local target = tonumber(move.target) or 0
  return target == 0 or target == 4 or target == 8 or target == 32
end

-- Two to five hits, by chance.
function MoveTraits.manyHits(move)
  return effect(move) == 29 or type(move.hits) == "table"
end

-- A move with no type of its own as the engine works it out: it neither
-- gains with its user's type nor asks the target's.
function MoveTraits.typeless(move)
  return effect(move) == MoveTraits.FUTURE_SIGHT or number(move) == MoveTraits.STRUGGLE
end

-- Mirror Move, Metronome, Sleep Talk, Nature Power and Assist use another
-- move, which is the one that counts.
local CALLS = set({ 9, 83, 97, 173, 180 })
function MoveTraits.calls(move) return CALLS[effect(move)] == true end

return MoveTraits
