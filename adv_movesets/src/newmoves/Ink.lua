-- Drawing by pixels, for the moves whose picture is not in the games: lists
-- of { x, y, color } as WaterShapes.band makes them (color: { r, g, b } or
-- { r, g, b, alpha }, 0 to 1), and the step that shows them.
local WaterShapes = require((...):gsub("Ink$", "WaterShapes"))
local Ink = { band = WaterShapes.band, noise = WaterShapes.noise }

function Ink.add(out, pixels)
  for _, pixel in ipairs(pixels) do out[#out + 1] = pixel end
end

-- Every pixel of the box round { x, y }, `rx` and `ry` to each side:
-- color(u, v), u and v from its middle, or nil for none.
function Ink.fill(out, x, y, rx, ry, color)
  for py = math.floor(y - ry), math.ceil(y + ry) do
    for px = math.floor(x - rx), math.ceil(x + rx) do
      local paint = color(px - x, py - y)
      if paint then out[#out + 1] = { px, py, paint } end
    end
  end
end

-- A straight line from one point to another, `half(part)` pixels to each
-- side, part = 0 to 1 along it.
function Ink.line(out, x1, y1, x2, y2, half, color)
  local long = math.max(1, math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2))
  local function at(d) return x1 + (x2 - x1) * d / long, y1 + (y2 - y1) * d / long end
  Ink.add(out, Ink.band(at, 0, long, function(d) return half(d / long) end, color))
end

-- An arc of the oval { x =, y =, rx =, ry =, tilt = }, from one angle to
-- another: half(part) and color(angle, side, wide).
function Ink.arc(out, oval, from, to, half, color)
  local long = math.max(1, (to - from) * math.max(oval.rx, oval.ry))
  local c, s = math.cos(oval.tilt or 0), math.sin(oval.tilt or 0)
  local function at(d)
    local angle = from + (to - from) * d / long
    local u, v = math.cos(angle) * oval.rx, math.sin(angle) * oval.ry
    return oval.x + u * c - v * s, oval.y + u * s + v * c
  end
  Ink.add(out, Ink.band(at, 0, long, function(d) return half(d / long) end, function(d, side, wide)
    return color(from + (to - from) * d / long, side, wide)
  end))
end

-- Whether { x, y } is inside the shape with those corners { x1, y1, x2, y2, ... }.
function Ink.inside(corners, x, y)
  local within, count = false, #corners
  local ax, ay = corners[count - 1], corners[count]
  for i = 1, count, 2 do
    local bx, by = corners[i], corners[i + 1]
    if (by > y) ~= (ay > y) and x < (ax - bx) * (y - by) / (ay - by) + bx then within = not within end
    ax, ay = bx, by
  end
  return within
end

-- 0 to 1, fast at first and slower at the end.
function Ink.eased(part)
  part = math.max(0, math.min(1, part))
  return 1 - (1 - part) * (1 - part)
end

-- Adds a movement that draws shape(frame, dx, dy, sprite): from the user's
-- middle, wherever it is by then, with the target's at { dx, dy } as it
-- began; nil once over.
function Ink.install(name, shape)
  WaterShapes.callback(name, function(s, frame)
    local vm = s._vm
    s.x, s.y = vm:battlerCenter(vm:attackerId())
    if not s._advTarget then s._advTarget = { vm:battlerCenter(vm:targetId()) } end
    return shape(frame, s._advTarget[1] - s.x, s._advTarget[2] - s.y, s)
  end)
end

-- The step for kit.script; opts: sub, its layer over the user (64 + n is n
-- behind it), or over the target if on = "target"; the rest is for the shape,
-- which finds it in sprite._op.
function Ink.step(name, opts)
  local step = WaterShapes.step(name, opts and opts.on or "attacker", 0)
  for key, value in pairs(opts or {}) do step[key] = value end
  step.subpriority = opts and opts.sub or step.subpriority
  return step
end

-- The step that waits until a drawing is `frames` further on: the engine's
-- player takes two more to go through a delay.
function Ink.rest(kit, frames) return kit.delay(math.max(1, frames - 2)) end

return Ink
