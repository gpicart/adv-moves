-- The rules of the effort values: at most 252 in a stat, as more is wasted,
-- and 510 in all.  A stat the game took over 252 keeps it until changed.
local Stats = require((...):gsub("[^.]+$", "") .. "Stats")

local Effort = { field = "evs", heading = "EV", MOST = 252, TOTAL = 510, FAST = 4 }

-- `value` for a stat, or the nearest the total has room for.
local function fit(values, key, value)
  local room = Effort.TOTAL - Stats.total(values) + values[key]
  return math.min(value, Effort.MOST, room)
end

-- Up (1) or down (-1) by one, or by `by`: FAST once the button has been held
-- for a while (Trainer.lua).
function Effort.step(values, key, way, by)
  local now = values[key]
  local goal = now + way * (by or 1)
  if way > 0 then return math.max(now, fit(values, key, goal)) end
  return math.max(0, math.min(Effort.MOST, goal))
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
  ui.bar(x, y + 14, wide, total / Effort.TOTAL, total >= Effort.TOTAL and ui.GOLD or ui.GREEN)
end

return Effort
