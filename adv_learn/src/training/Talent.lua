-- The rules of the individual values: from 0 to 31, each on its own.
local Talent = { field = "ivs", heading = "IV", MOST = 31 }

-- Hidden Power's sixteen types, in the order the game counts them, with the
-- colour of each.
Talent.TYPES = {
  { "FIGHT", 192, 48, 40 }, { "FLYING", 144, 120, 224 }, { "POISON", 160, 64, 160 }, { "GROUND", 184, 144, 56 },
  { "ROCK", 168, 144, 48 }, { "BUG", 136, 152, 24 }, { "GHOST", 112, 88, 152 }, { "STEEL", 128, 128, 168 },
  { "FIRE", 232, 112, 40 }, { "WATER", 88, 128, 232 }, { "GRASS", 80, 168, 56 }, { "ELECTR", 208, 160, 16 },
  { "PSYCHC", 240, 80, 128 }, { "ICE", 88, 168, 184 }, { "DRAGON", 112, 56, 248 }, { "DARK", 112, 88, 72 },
}
local ORDER = { "hp", "atk", "def", "spe", "spa", "spd" }

-- Hidden Power's place in the list and its power, which come from the last
-- and the second to last bit of the six.
function Talent.hiddenPower(values)
  local kind, power = 0, 0
  for i, key in ipairs(ORDER) do
    local value, weight = values[key], 2 ^ (i - 1)
    kind = kind + value % 2 * weight
    power = power + math.floor(value / 2) % 2 * weight
  end
  return math.floor(kind * 15 / 63) + 1, math.floor(power * 40 / 63) + 30
end

function Talent.step(values, key, way)
  return math.max(0, math.min(Talent.MOST, values[key] + way))
end

-- SELECT: the most, and from there nothing, which a slow team may want.
function Talent.jump(values, key) return values[key] < Talent.MOST and Talent.MOST or 0 end

-- Under the Pokemon's name: what Hidden Power would be.
function Talent.aside(ui, values, x, y, wide)
  local number, power = Talent.hiddenPower(values)
  local kind = Talent.TYPES[number]
  ui.text("HIDDEN POWER", x, y - 1, ui.GREY, true)
  ui.box({ kind[2], kind[3], kind[4] }, x, y + 11, 42, 12, 3)
  ui.text(kind[1], x + 21 - math.floor(ui.width(kind[1], true) / 2), y + 10, ui.WHITE, true)
  ui.textTo(x + wide, tostring(power), y + 10, ui.INK)
end

return Talent
