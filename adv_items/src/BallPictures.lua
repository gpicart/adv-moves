-- The four balls of src/Balls.lua as they are thrown, and beside a Pokemon in
-- its summary: src/BallArt.lua's three frames, shut, half open and open.
--
-- The engine's own pictures are 0 to 11, and A Tale Across the Sea's follow
-- them; ours start far from both.  The light a ball opens with is one of the
-- engine's, which knows only its own twelve.
local BallPictures = {}

BallPictures.FIRST = 100
local SIDE, FRAMES = 16, 3

-- The three frames of a ball, one under the other, as a LOVE image.
local function imageOf(love, art)
  local data = love.image.newImageData(SIDE, SIDE * FRAMES)
  for y, row in ipairs(art.rows) do
    for x = 1, #row do
      local c = art.colors[row:sub(x, x)]
      if c then data:setPixel(x - 1, y - 1, c[1] / 255, c[2] / 255, c[3] / 255, 1) end
    end
  end
  local image = love.graphics.newImage(data)
  image:setFilter("nearest", "nearest")
  return image
end

local function quadsOf(love)
  local quads = {}
  for frame = 0, FRAMES - 1 do
    quads[frame] = love.graphics.newQuad(0, frame * SIDE, SIDE, SIDE, SIDE, SIDE * FRAMES)
  end
  return quads
end

local function drawOurs(env)
  local images, quads = {}, nil
  env.Patch.wrap(env.BattleUi, "ballQuad", "adv_items.balls", function(original, picture, frame)
    local ball = env.rows[(tonumber(picture) or 0) - BallPictures.FIRST + 1]
    if not ball then return original(picture, frame) end
    local love = env.love()
    quads = quads or quadsOf(love)
    images[picture] = images[picture] or imageOf(love, env.art[ball.id])
    frame = math.max(0, math.min(FRAMES - 1, math.floor(tonumber(frame) or 0)))
    return images[picture], quads[frame], picture
  end)
end

-- An item is one of our pictures, but it opens as one of the engine's.
local function openOurs(env)
  local BallOpen, wrap = env.BallOpen, env.Patch.wrap
  local pictures, light, opening = {}, {}, false
  for i, ball in ipairs(env.rows) do
    pictures[ball.number], light[ball.number] = BallPictures.FIRST + i - 1, ball.light
  end
  wrap(BallOpen, "ballIdForItem", "adv_items.balls", function(original, item)
    local number = tonumber(item)
    if opening then return original(light[number] or item) end
    return pictures[number] or original(item)
  end)
  for _, name in ipairs({ "start", "startParticles" }) do
    wrap(BallOpen, name, "adv_items.balls", function(original, ...)
      opening = true
      local ok, result = pcall(original, ...)
      opening = false
      if not ok then error(result, 0) end
      return result
    end)
  end
end

-- env = { BattleUi, BallOpen, Patch, love(), rows, art }: Balls.ROWS and the
-- `thrown` of src/BallArt.lua.
function BallPictures.install(env)
  drawOurs(env)
  openOurs(env)
end

return BallPictures
