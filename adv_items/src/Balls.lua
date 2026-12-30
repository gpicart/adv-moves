-- The four balls of the later games (docs/dev/balls-plan.md): their records,
-- in the content registries of a Gen 3 game.  When each is better than a
-- Poke Ball is src/BallRules.lua's.
--
-- The numbers are fixed, as those of src/Items.lua: a save holds a ball, and
-- a caught Pokemon remembers its own, by number.
local Balls = {}

Balls.PLAIN = 10  -- a Poke Ball: the engine counts in tenths

-- `light`: the game's ball whose light it opens with, by its item number.
Balls.ROWS = {
  { id = "QUICK_BALL", number = 741, name = "QUICK BALL", price = 1000, light = 10,
    description = "A BALL that is best\nthrown on the first\nturn of a battle." },
  { id = "DUSK_BALL", number = 742, name = "DUSK BALL", price = 1000, light = 11,
    description = "A BALL that works\nwell at night and\nin caves." },
  { id = "HEAL_BALL", number = 743, name = "HEAL BALL", price = 300, light = 8,
    description = "A BALL that heals\nthe POKéMON caught\nin it." },
  { id = "DREAM_BALL", number = 744, name = "DREAM BALL", price = 1000, light = 1,
    description = "A BALL that works\nwell on a sleeping\nPOKéMON." },
}

-- The registry id of an item number, or nil when it is not one of these.
Balls.BY_NUMBER = {}
for _, ball in ipairs(Balls.ROWS) do Balls.BY_NUMBER[ball.number] = ball.id end

-- Adds the records to `content` (mod.content).  Returns the ids the game
-- refused, with the reason.
function Balls.register(content)
  local refused = {}
  for _, ball in ipairs(Balls.ROWS) do
    local ok, reason = content.items:register(ball.id, {
      name = ball.name, index = ball.number, price = ball.price, pocket = "POKE_BALLS", description = ball.description,
    })
    if ok then ok, reason = content.balls:register(ball.id, { multiplier = Balls.PLAIN }) end
    if not ok then refused[#refused + 1] = ball.id .. " (" .. tostring(reason) .. ")" end
  end
  return refused
end

return Balls
