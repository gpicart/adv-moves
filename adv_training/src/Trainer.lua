-- The screen of the six bars: what was, what will be, and the question
-- before paying.  `rules` says how a value moves (Effort.lua).
local Stats = require((...):gsub("[^.]+$", "") .. "Stats")

local Trainer = {}
Trainer.__index = Trainer

local HOLD, EVERY = 20, 3  -- frames before a held direction repeats, and between

-- env = { calc(mon, field, values) -> stats, sound(name), close() }
-- shown = { title, price }; done(changed) is called once, on leaving.
function Trainer.new(env, rules, mon, shown, done)
  local was = Stats.copy(mon[rules.field])
  local self = setmetatable({ env = env, rules = rules, mon = mon, shown = shown, done = done,
    was = was, values = Stats.copy(was), cursor = 1, held = 0 }, Trainer)
  self.before = env.calc(mon, rules.field, was)
  self:work()
  return self
end

function Trainer:work() self.after = self.env.calc(self.mon, self.rules.field, self.values) end

function Trainer:set(value)
  local key = Stats.ROWS[self.cursor].key
  if value == self.values[key] then return false end
  self.values[key] = value
  self:work()
  return true
end

function Trainer:leave(changed)
  self.env.close()
  if changed then self.env.apply(self.mon, self.rules.field, self.values) end
  self.done(changed)
end

-- YES is 1 and NO is 2.
function Trainer:answer(input)
  if input:wasPressed("up") or input:wasPressed("down") then
    self.asking = 3 - self.asking
    self.env.sound("SE_SELECT")
  elseif input:wasPressed("b") or input:wasPressed("a") and self.asking == 2 then
    self.asking = nil
    self.env.sound("SE_SELECT")
  elseif input:wasPressed("a") then
    self.env.sound("SE_SHOP")
    self:leave(true)
  end
end

-- Left and right, once and then repeating while held.
function Trainer:sideways(input)
  local way = input:isDown("right") and 1 or input:isDown("left") and -1 or 0
  if input:wasPressed("right") then way = 1 elseif input:wasPressed("left") then way = -1 end
  if way == 0 or way ~= self.way then self.held = 0 end
  self.way = way
  if way == 0 then return end
  local moves = self.held == 0 or self.held >= HOLD and (self.held - HOLD) % EVERY == 0
  self.held = self.held + 1
  if not moves then return end
  local moved = self:set(self.rules.step(self.values, Stats.ROWS[self.cursor].key, way))
  if moved or self.held == 1 then self.env.sound(moved and "SE_SELECT" or "SE_FAILURE") end
end

function Trainer:choose(input)
  local step = input:wasPressed("down") and 1 or input:wasPressed("up") and -1
  if step then
    self.cursor = (self.cursor - 1 + step) % #Stats.ROWS + 1
    self.env.sound("SE_SELECT")
  elseif input:wasPressed("select") then
    self:set(self.rules.jump(self.values, Stats.ROWS[self.cursor].key))
    self.env.sound("SE_SELECT")
  elseif input:wasPressed("b") then
    self.env.sound("SE_SELECT")
    self:leave(false)
  elseif input:wasPressed("a") then
    self.env.sound("SE_SELECT")
    if Stats.same(self.was, self.values) then return self:leave(false) end
    self.asking = 1
  else
    self:sideways(input)
  end
end

function Trainer:handleInput(input)
  if self.asking then return self:answer(input) end
  return self:choose(input)
end

return Trainer
