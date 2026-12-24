-- What each new Fairy move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

function T.PLAY_ROUGH(t)
  t.use("PLAY_ROUGH", { chance = 100 })
  t.check(t.stage(t.them, "attack") == -1, "lowers Attack")
end

function T.PIXIE_SLAP(t)
  t.use("PIXIE_SLAP")
  t.check(t.damage > 0 and t.stage(t.them, "attack") == 0, "a plain hit")
end

function T.SPIRIT_BREAK(t)
  t.use("SPIRIT_BREAK")
  t.check(t.stage(t.them, "spAtk") == -1, "always lowers Sp. Atk")
  -- A sure drop goes past Clear Body, as Icy Wind's does in these games.
  t.them.ability = 29
  t.use("SPIRIT_BREAK")
  t.check(t.stage(t.them, "spAtk") == -1, "as Icy Wind against Clear Body")
end

function T.DISARMING_VOICE(t)
  t.use("DISARMING_VOICE", { roll = true })
  t.check(t.damage > 0, "hits")
  t.them.stages.evasion, t.me.stages.accuracy = 6, -6
  local landed = 0
  for _ = 1, 10 do
    t.ad:setHp(t.them, 999)
    if t.use("DISARMING_VOICE", { keep = true, roll = true }) > 0 then landed = landed + 1 end
  end
  t.check(landed == 10, "never misses: " .. landed .. " of 10")
  t.them.ability = 43  -- Soundproof
  t.use("DISARMING_VOICE", { roll = true })
  t.check(t.damage == 0, "Soundproof stops it")
end

function T.DRAINING_KISS(t)
  t.use("DRAINING_KISS", { userHp = 100 })
  t.check(t.hp(t.me) == 100 + math.floor(t.damage * 3 / 4), "gives back three quarters")
  t.use("DRAINING_KISS", { userHp = 100, hp = 8 })
  t.check(t.fainted(t.them) and t.hp(t.me) == 106, "also on a knock-out")
  t.them.ability = 64  -- Liquid Ooze
  t.use("DRAINING_KISS", { userHp = 500 })
  t.check(t.hp(t.me) == 500 - math.floor(t.damage * 3 / 4), "Liquid Ooze hurts")
end

function T.DAZZLING_GLEAM(t)
  local row = require("src.core.game3.battle.moves").get("DAZZLING_GLEAM")
  t.check(row.target == 8, "aims at both foes")
end

function T.MOONBLAST(t)
  t.use("MOONBLAST", { chance = 100 })
  t.check(t.stage(t.them, "spAtk") == -1, "lowers Sp. Atk")
  t.use("MOONBLAST", { chance = 0 })
  t.check(t.stage(t.them, "spAtk") == 0, "not always")
end

return T
