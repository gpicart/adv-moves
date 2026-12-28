-- What each new Ghost move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

local function number(id) return require("src.core.game3.battle.moves").numForName(id) end

function T.SOUL_WISP(t)
  local function hit()
    return (require("src.core.game3.battle.damage").calc(t.me, t.them,
      require("src.core.game3.battle.moves").get(number("SOUL_WISP")),
      { forceCrit = false, forceRoll = 100, adapter = t.ad, st = t.st, rng = function(low) return low end }))
  end
  t.use("SOUL_WISP")
  t.check(t.damage > 0 and t.status(t.them) == nil, "damage and nothing else")
  local plain = hit()
  t.me.stages.spAtk = 2
  t.check(hit() >= plain * 1.8, "special: Sp. Atk counts")
  t.types(t.them, t.TYPE.NORMAL)
  t.use("SOUL_WISP")
  t.check(t.damage == 0, "nothing to a Normal type")
end

function T.SHADOW_SNEAK(t)
  t.types(t.them, t.TYPE.NORMAL)
  t.use("SHADOW_SNEAK")
  t.check(t.damage == 0, "nothing to a Normal type")
end

function T.SHADOW_CLAW(t)
  local row = require("src.core.game3.battle.moves").get(number("SHADOW_CLAW"))
  t.check(tonumber(row.effect) == require("src.core.game3.battle.effect_ids").HIGH_CRITICAL, "high critical-hit ratio")
end

function T.PHANTOM_FORCE(t)
  t.use("PHANTOM_FORCE")
  t.check(t.damage == 0 and t.me.semiInvulnerable, "vanishes on the first turn")
  t.check(table.concat(t.lines, " "):find("vanished", 1, true) ~= nil, "its text")
  t.use("SWIFT", { by = "them", keep = true })
  t.check(t.damage == 0, "Swift does not reach it")
  t.use("GUST", { by = "them", keep = true })
  t.check(t.damage == 0, "nor does Gust, which reaches Fly")
  t.them.expProtected = true
  t.use("PHANTOM_FORCE", { keep = true })
  t.check(t.damage > 0 and not t.me.semiInvulnerable, "strikes on the second, through Protect")
  t.check(not t.them.expProtected, "and lifts it")
  t.use("FLY")
  t.use("GUST", { by = "them", keep = true })
  t.check(t.damage > 0, "Gust still reaches Fly")
  t.use("FLY", { keep = true })
end

function T.HEX(t)
  t.use("HEX")
  local Damage = require("src.core.game3.battle.damage")
  local row = require("src.core.game3.battle.moves").get(number("HEX"))
  local function hit() return (Damage.calc(t.me, t.them, row, { forceCrit = false, forceRoll = 100, adapter = t.ad,
    st = t.st, rng = function(low) return low end })) end
  local plain = hit()
  t.them.status = "PAR"
  t.check(hit() >= plain * 1.9, "twice as strong on a status problem")
  t.them.status = nil
  t.check(hit() == plain, "and not without one")
end

return T
