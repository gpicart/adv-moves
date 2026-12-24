-- What each new Fairy move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

function T.PLAY_ROUGH(t)
  t.use("PLAY_ROUGH", { chance = 100 })
  t.check(t.stage(t.them, "attack") == -1, "lowers Attack")
end

return T
