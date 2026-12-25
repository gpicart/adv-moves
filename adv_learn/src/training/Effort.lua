-- The rules of the effort values: at most 252 in a stat, as more is wasted,
-- and 510 in all.  A stat the game took over 252 keeps it until changed.
local Stats = require((...):gsub("[^.]+$", "") .. "Stats")

local Effort = { field = "evs", heading = "EV", MOST = 252, TOTAL = 510, STEP = 4 }

-- `value` for a stat, or the nearest the total has room for.
local function fit(values, key, value)
  local room = Effort.TOTAL - Stats.total(values) + values[key]
  return math.min(value, Effort.MOST, room - room % Effort.STEP)
end

-- One step up (1) or down (-1), to a multiple of four: the ones between
-- add nothing.
function Effort.step(values, key, way)
  local now, step = values[key], Effort.STEP
  if way > 0 then return math.max(now, fit(values, key, now - now % step + step)) end
  return math.max(0, math.min(Effort.MOST, math.ceil(now / step) * step - step))
end

-- SELECT: nothing at all, or all there is room for.
function Effort.jump(values, key)
  if values[key] > 0 then return 0 end
  return fit(values, key, Effort.MOST)
end

-- Under the Pokemon's name: how much of the total is used.
function Effort.aside(ui, values, x, y, wide)
  local total = Stats.total(values)
  ui.text("USED", x, y, ui.GREY, true)
  ui.textTo(x + wide, total .. "/" .. Effort.TOTAL, y, ui.INK)
  ui.bar(x, y + 14, wide, total / Effort.TOTAL, total > Effort.TOTAL - Effort.STEP and ui.GOLD or ui.GREEN)
end

return Effort
