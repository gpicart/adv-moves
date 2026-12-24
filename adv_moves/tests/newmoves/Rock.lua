-- What each new Rock move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

function T.STONE_EDGE(t)
  local E = require("src.core.game3.battle.effect_ids")
  t.use("STONE_EDGE")
  local row = require("src.core.game3.battle.moves").get("STONE_EDGE")
  t.check(row.effect == E.HIGH_CRITICAL, "critical hits more often")
  t.use("STONE_EDGE", { accuracy = 0 })
  t.check(t.damage == 0, "can miss")
end

function T.POWER_GEM(t)
  t.types(t.them, t.TYPE.FLYING)
  t.use("POWER_GEM")
  t.check(table.concat(t.lines, " "):lower():find("super effective"), "a Rock move")
end

return T
