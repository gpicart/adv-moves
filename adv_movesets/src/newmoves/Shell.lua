-- Shell Smash's shell, drawn pixel by pixel (Ink.lua): it closes over the
-- user, cracks blow after blow and flies apart in its own pieces.
local Ink = require((...):gsub("Shell$", "Ink"))
local Shell = {}

local NAME = "AdvMovesShell"
local WIDE, TALL = 37, 34
Shell.CLOSE = 9                    -- frames it takes to be whole
Shell.CRACKS = { 14, 24, 34 }      -- the frames of the blows from inside
Shell.BURST = 44
local FLY, FALL = 24, 0.2
-- The middles of its pieces, in halves of the shell.
local PIECES = {
  { -0.62, -0.42 }, { -0.12, -0.72 }, { 0.44, -0.58 }, { 0.78, -0.08 }, { 0.12, -0.12 }, { -0.4, 0.14 },
  { -0.82, 0.3 }, { 0.5, 0.42 }, { -0.1, 0.62 }, { -0.5, 0.72 }, { 0.32, 0.86 },
}
local EDGE, DEEP, BROWN = { 0.24, 0.11, 0.06 }, { 0.5, 0.27, 0.13 }, { 0.73, 0.45, 0.22 }
local TAN, SHINE, HOT = { 0.9, 0.67, 0.38 }, { 1, 0.93, 0.74 }, { 1, 0.98, 0.72 }

-- The piece of the shell a point belongs to, and how near it is to the next.
local function pieceOf(u, v)
  u, v = u + (Ink.noise(u * 6 + 9, v * 6) - 0.5) * 0.22, v + (Ink.noise(u * 6, v * 6 + 31) - 0.5) * 0.22
  local best, near, second = 1, 9, 9
  for i, at in ipairs(PIECES) do
    local far = math.sqrt((u - at[1]) ^ 2 + (v - at[2]) ^ 2)
    if far < near then best, near, second = i, far, near elseif far < second then second = far end
  end
  return best, second - near
end

-- Its ribs run from the hinge under it, as a scallop's do.
local function shellColor(u, v, r)
  if r > 0.94 then return EDGE end
  local rib = (math.atan2(u, 1.25 - v) * 7.5) % 1
  if rib < 0.13 then return DEEP end
  local band = Ink.noise(3, math.sqrt(u * u + (1.25 - v) ^ 2) * 5)
  if rib > 0.42 and rib < 0.62 and v < 0.1 then return SHINE end
  return band > 0.52 and TAN or BROWN
end

-- Every pixel of the whole shell once: { x, y, color, piece, near }.
local whole
local function pixels()
  if whole then return whole end
  whole = {}
  Ink.fill(whole, 0, 0, WIDE, TALL, function(x, y)
    local u, v = x / WIDE, y / TALL
    local r = math.sqrt(u * u + v * v)
    if r > 1 then return nil end
    local piece, near = pieceOf(u, v)
    return { shellColor(u, v, r), piece, near }
  end)
  return whole
end

local function standing(frame)
  local out, blows = {}, 0
  for _, at in ipairs(Shell.CRACKS) do if frame >= at then blows = blows + 1 end end
  local hot = frame >= Shell.BURST - 5
  local seen = TALL * (1 - 2 * Ink.eased((frame + 1) / Shell.CLOSE))
  for _, pixel in ipairs(pixels()) do
    local color, piece, near = pixel[3][1], pixel[3][2], pixel[3][3]
    local broken = near < 0.03 * blows and piece % 3 < blows
    if broken then color = hot and HOT or EDGE end
    if pixel[2] >= seen then out[#out + 1] = { pixel[1], pixel[2], color } end
  end
  return out
end

local function flying(age)
  local out = {}
  for _, pixel in ipairs(pixels()) do
    local own, near = pixel[3][2], pixel[3][3]
    if near > 0.03 + 0.5 * (age / FLY) ^ 2 then  -- each wears away from its edge in
      local at = PIECES[own]
      local x = pixel[1] + at[1] * 5.2 * age
      local y = pixel[2] + (at[2] * 3.6 - 1.7) * age + FALL * age * age / 2
      out[#out + 1] = { math.floor(x + 0.5), math.floor(y + 0.5), near < 0.08 and EDGE or pixel[3][1] }
    end
  end
  return out
end

function Shell.pixelsAt(frame)
  if frame >= Shell.BURST + FLY then return nil end
  return frame < Shell.BURST and standing(frame) or flying(frame - Shell.BURST)
end

function Shell.install() Ink.install(NAME, Shell.pixelsAt) end
function Shell.step() return Ink.step(NAME) end

return Shell
