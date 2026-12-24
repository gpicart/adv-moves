-- What each new Steel move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

function T.BULLET_PUNCH(t)
  t.use("BULLET_PUNCH")
  t.check(t.damage > 0 and require("src.core.game3.battle.moves").get("BULLET_PUNCH").priority == 1, "goes first")
end

function T.IRON_HEAD(t)
  t.use("IRON_HEAD", { chance = 100 })
  t.check(t.them.flinched, "makes flinch")
  t.use("IRON_HEAD", { chance = 0 })
  t.check(not t.them.flinched, "not always")
end

function T.MIRROR_SHOT(t)
  t.use("MIRROR_SHOT", { chance = 100 })
  t.check(t.stage(t.them, "accuracy") == -1, "lowers accuracy")
end

function T.FLASH_CANNON(t)
  t.use("FLASH_CANNON", { chance = 100 })
  t.check(t.stage(t.them, "spDef") == -1, "lowers Sp. Def")
end

function T.GYRO_BALL(t)
  local rule = require("src.core.game3.battle.damage").calc
  local function power(mine, theirs)
    t.use("GYRO_BALL")
    t.me.mon.speed, t.them.mon.speed = mine, theirs
    local _, info = rule(t.me, t.them, require("src.core.game3.battle.moves").get("GYRO_BALL"),
      { adapter = t.ad, st = t.st, rng = t.ad:rng() })
    return info.power
  end
  t.check(power(100, 100) == 26, "26 at the same Speed: " .. tostring(power(100, 100)))
  t.check(power(50, 200) == 101, "101 against one four times as fast: " .. tostring(power(50, 200)))
  t.check(power(10, 500) == 150, "150 at most")
  t.check(power(500, 10) == 1, "1 at least")
end

return T
