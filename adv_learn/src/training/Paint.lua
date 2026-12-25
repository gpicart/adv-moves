-- The screens' brush: colours, boxes, bars, text and the Pokemon's picture,
-- on the game's 240x160 screen.  After the one of gpicart/adv-dex.
local Paint = {}

Paint.DARK, Paint.WHITE = { 30, 34, 54 }, { 248, 248, 248 }
Paint.INK, Paint.GREY = { 40, 44, 64 }, { 120, 126, 146 }
Paint.GREEN, Paint.ORANGE = { 40, 152, 96 }, { 216, 112, 16 }
Paint.RED, Paint.BLUE = { 216, 56, 48 }, { 64, 112, 208 }
Paint.GOLD, Paint.CREAM = { 232, 168, 24 }, { 255, 240, 200 }
Paint.LINE, Paint.EDGE = { 208, 212, 224 }, { 200, 206, 220 }
Paint.PANEL, Paint.CARD = { 234, 237, 246 }, { 240, 243, 250 }

local TROUGH, HOLLOW = { 182, 189, 206 }, { 214, 219, 232 }
local CLEAR = { 0, 0, 0, 0 }
-- Ruby and Sapphire's font has no button pictures.
local PLAIN = { ["{A_BUTTON}"] = "A", ["{B_BUTTON}"] = "B", ["{DPAD_LEFTRIGHT}"] = "L/R",
  ["{DPAD_ANY}"] = "PAD" }

local function color(rgb) love.graphics.setColor(rgb[1] / 255, rgb[2] / 255, rgb[3] / 255, 1) end

function Paint.box(rgb, x, y, w, h, round)
  color(rgb)
  love.graphics.rectangle("fill", x, y, w, h, round, round)
end

-- A box with a one pixel edge.
function Paint.frame(edge, fill, x, y, w, h)
  Paint.box(edge, x, y, w, h, 3)
  Paint.box(fill, x + 1, y + 1, w - 2, h - 2, 2)
end

-- A bar 7 high, filled up to `part` (0 to 1), its top edge lit.
function Paint.bar(x, y, w, part, rgb)
  Paint.box(TROUGH, x, y, w, 7, 1)
  Paint.box(HOLLOW, x + 1, y + 1, w - 2, 5)
  local long = math.floor((w - 2) * math.min(part, 1) + 0.5)
  if long < 1 then return end
  local light = {}
  for i, value in ipairs(rgb) do light[i] = math.min(255, value + 64) end
  Paint.box(rgb, x + 1, y + 1, long, 5)
  Paint.box(light, x + 1, y + 1, long, 1)
end

-- The bar at the top: who, and what they charge.
function Paint:head(title, price)
  Paint.box(Paint.WHITE, 0, 0, 240, 160)
  Paint.box(Paint.DARK, 0, 0, 240, 19)
  self.text(title, 6, 2, Paint.WHITE)
  self.textTo(234, price, 3, Paint.WHITE)
end

-- The bar at the bottom: { x, words, whether they stand out }.
function Paint:keys(list)
  Paint.box(Paint.PANEL, 0, 146, 240, 14)
  Paint.box(Paint.EDGE, 0, 146, 240, 1)
  for _, key in ipairs(list) do self.text(key[2], key[1], 146, key[3] and Paint.INK or Paint.GREY, true) end
end

-- The part of the brush that needs the engine: its `Font` and `Pokemon`, and
-- `plain()`, true in Ruby and Sapphire.
function Paint.new(Font, Pokemon, plain)
  local self = setmetatable({}, { __index = Paint })
  local function fit(text) return plain() and text:gsub("{[%u_]+}", PLAIN) or text end

  function self.width(text, small) return Font.measure(fit(text), { small = small }) end

  function self.text(text, x, y, rgb, small)
    local up = small and plain() and 4 or 0
    local fg = { rgb[1] / 255, rgb[2] / 255, rgb[3] / 255, 1 }
    Font.draw(fit(text), x, y - up, { small = small, colors = { fg = fg, shadow = CLEAR } })
  end

  -- Small text that ends at `right`.
  function self.textTo(right, text, y, rgb) self.text(text, right - self.width(text, true), y, rgb, true) end

  function self.monIcon(mon, x, y)
    local icon = Pokemon.monIcon(mon)
    if not icon then return end
    color(Paint.WHITE)
    love.graphics.draw(icon.image, icon.quads[0], x, y)
  end

  -- The Pokemon as it is: shiny, letter, spots.
  function self.portrait(mon, x, y)
    local pic = Pokemon.monFrontPic(mon, nil, "summary")
    if not (pic and pic.image) then return end
    color(Paint.WHITE)
    local quad = pic.quad or love.graphics.newQuad(0, 0, 64, 64, pic.image:getDimensions())
    love.graphics.draw(pic.image, quad, x, y)
  end
  return self
end

return Paint
