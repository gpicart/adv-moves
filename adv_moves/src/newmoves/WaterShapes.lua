-- Solid shapes of water for Aqua Tail and Scald: a tail that whips over
-- the target and a jet.  Both are discs close enough to run together, with
-- a light core; the engine has no such movements, so the discs have
-- callbacks of their own.
local WaterShapes = {}

local TAIL, JET = "AdvMovesWaterTail", "AdvMovesWaterJet"

-- The tail is LENGTH discs in a row out of the user.
local LENGTH, GAP = 11, 6      -- discs, and pixels from one to the next
local PIVOT = { 36, 20 }       -- from the target to where the tail comes out
local BEFORE, AFTER = 2.5, 0.7 -- how far it swings before and past the target
local FRAMES, LAG = 20, 0.6    -- of the swing; each disc trails the last one
local FLIGHT = 16              -- a jet's frames from the user to the target

-- How thick the tail is at disc `k`, 1 being the whole 16 pixels: it
-- swells to the middle and ends in a point.
local function thickness(k)
  return 0.55 + 0.75 * math.sin(math.pi * (k + 1) / (LENGTH + 2)) - 0.03 * k
end

-- Where the tail's disc `k` is at `frame`, from the target's middle; `way`
-- is 1 when the player's Pokemon attacks and -1 when the foe's does.  nil
-- once over.
function WaterShapes.tailAt(k, frame, way)
  local swing = (frame - k * LAG) / FRAMES
  if swing > 1 then return nil end
  swing = math.max(swing, 0) ^ 1.5  -- slow at first
  local x, y = -PIVOT[1] * way, PIVOT[2] * way
  local angle = math.atan2(-y, -x) + way * (swing * (BEFORE + AFTER) - BEFORE)
  local far = 4 + k * GAP
  return x + math.cos(angle) * far, y + math.sin(angle) * far
end

-- A sprite's callback from move(op, frame, sprite), which gives where it is
-- from where it was put, or nil once over.
local function callback(sprites, move)
  return function(s)
    local own = s._advWater
    if not own then
      own = { frame = 0, x = s.x, y = s.y, dx = s._targetX - s.x, dy = s._targetY - s.y,
        way = s._vm.isReversed and -1 or 1 }
      s._advWater, s.scaleX, s.scaleY = own, s._op.scale, s._op.scale
    end
    local x, y = move(s._op, own.frame, own)
    if not x then return sprites.release(s) end
    s.x, s.y, own.frame = own.x + x, own.y + y, own.frame + 1
  end
end

function WaterShapes.install()
  local callbacks = require("src.core.game3.battle.anim_callbacks")
  local sprites = require("src.core.game3.battle.anim_sprites")
  callbacks[TAIL] = callback(sprites, function(op, frame, own) return WaterShapes.tailAt(op.piece, frame, own.way) end)
  callbacks[JET] = callback(sprites, function(op, frame, own)
    local done = (frame + op.piece) / FLIGHT
    if done <= 1 then return own.dx * done, own.dy * done end
  end)
end

-- One disc and its core.  Paint WATER_ORB and GLOWY_BLUE_ORB.
local function disc(name, who, x, piece, scale)
  local function step(template, tag, size, sub, least)
    return { op = "createsprite", template = template, callback = name, tag = tag, animBattler = who,
      subpriority = sub, w = size, h = size, args = { x, 0 }, piece = piece, scale = math.max(least or 0, scale) }
  end
  return { step("gHydroPumpOrbSpriteTemplate", "WATER_ORB", 16, 4), step("", "GLOWY_BLUE_ORB", 8, 8, 0.9) }
end

function WaterShapes.tail()
  local out = {}
  for k = 0, LENGTH - 1 do out[k + 1] = disc(TAIL, "target", 0, k, thickness(k)) end
  return out
end

-- A step of the jet, the discs of 3 frames: one after another, with a
-- delay of 1 between them (3 frames, from one step to the next).
function WaterShapes.jet()
  return { disc(JET, "attacker", 14, 0, 1), disc(JET, "attacker", 14, 1, 1), disc(JET, "attacker", 14, 2, 1) }
end

return WaterShapes
