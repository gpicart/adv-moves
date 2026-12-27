-- A mod's own items' pictures (docs/dev/items-plan.md) in the bag, the marts
-- and the PC.  The games' packs hold none for them: FireRed and
-- LeafGreen would show nothing and Emerald its "go back" arrow.
local Icons = {}

Icons.SIZE = 24

-- One item's picture from its rows of letters, as a LOVE image.
local function build(love, art)
  local data = love.image.newImageData(Icons.SIZE, Icons.SIZE)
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

-- env = { art, byNumber, love(), Patch, tag, toNumber(id) }; `tag`, the mod's
-- own.  Returns a function that gives an item number's picture, or nil for the games' own items; each is built once.
function Icons.source(env)
  local made = {}
  return function(number)
    local id = env.byNumber[tonumber(number)]
    local art = id and env.art[id]
    if not art then return nil end
    made[id] = made[id] or build(env.love(), art)
    return made[id]
  end
end

-- FireRed and LeafGreen's screens ask for an image.
function Icons.installKanto(env, BagChrome)
  local ours = Icons.source(env)
  env.Patch.wrap(BagChrome, "iconImage", env.tag, function(original, id)
    return ours(env.toNumber(id)) or original(id)
  end)
end

-- Emerald, Ruby and Sapphire's screens ask for the drawing itself.
function Icons.installHoenn(env, BagChrome)
  local ours = Icons.source(env)
  env.Patch.wrap(BagChrome, "drawItemIcon", env.tag, function(original, index, x, y, rotation, ox, oy)
    local image = ours(index)
    if not image then return original(index, x, y, rotation, ox, oy) end
    local G = env.love().graphics
    G.setColor(1, 1, 1, 1)
    G.draw(image, x, y, rotation or 0, 1, 1, ox or 0, oy or 0)
  end)
end

return Icons
