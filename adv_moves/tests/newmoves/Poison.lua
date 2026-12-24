-- What each new Poison move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

local function poisons(id)
  return function(t)
    t.use(id, { chance = 100 })
    t.check(t.status(t.them) == "PSN", "poisons")
    t.types(t.them, t.TYPE.POISON)
    t.use(id, { chance = 100 })
    t.check(t.damage > 0 and not t.status(t.them), "not a Poison type")
  end
end

T.POISON_JAB = poisons("POISON_JAB")
T.GUNK_SHOT = poisons("GUNK_SHOT")

-- The damage of a hit that is not critical.
local function plainHit(t, id, opts)
  for _ = 1, 50 do
    t.ad:setHp(t.them, 999)
    local damage = t.use(id, opts)
    if not table.concat(t.lines, " "):lower():find("critical", 1, true) then return damage end
  end
end

function T.VENOSHOCK(t)
  local plain = plainHit(t, "VENOSHOCK")
  for _, status in ipairs({ "PSN", "TOX", "BRN" }) do
    t.ad:clearStatus(t.them)
    t.ad:applyStatus(t.them, status)
    local damage = plainHit(t, "VENOSHOCK", { keep = true })
    local doubled = damage > plain * 1.5
    t.check(doubled == (status ~= "BRN"), ("on %s: %d, plain %d"):format(status, damage, plain))
  end
  t.ad:clearStatus(t.them)
end

-- The target's Pokemon comes in again, as the engine does it.
local function comeIn(t)
  t.lines = {}
  local say = t.ad._say
  t.ad._say = function(text) t.lines[#t.lines + 1] = text end
  t.ad:clearStatus(t.them)
  require("src.core.game3.battle.engine").switchInEffects(t.st, t.ad, t.them, { spikes = true })
  t.ad._say = say
  return t.status(t.them)
end

local function said(t, text) return table.concat(t.lines, " "):find(text, 1, true) ~= nil end

local function checkWhoIsPoisoned(t)
  t.types(t.them, t.TYPE.FLYING, t.TYPE.POISON)
  t.check(not comeIn(t) and #t.lines == 0, "a Flying type passes over them")
  t.types(t.them, t.TYPE.STEEL)
  t.check(not comeIn(t), "a Steel type is safe")
  t.types(t.them, t.TYPE.NORMAL)
  t.them.ability = 26  -- Levitate
  t.check(not comeIn(t), "Levitate passes over them")
  t.plain()
  t.them.substituteHP = 10
  t.check(not comeIn(t), "a Substitute takes them")
  t.them.substituteHP = nil
end

function T.TOXIC_SPIKES(t)
  local side = t.ad:ownSide(t.them)
  t.types(t.them, t.TYPE.NORMAL)
  side.advToxicSpikes = nil
  t.use("TOXIC_SPIKES")
  t.check(said(t, "around the foe's side"), "says where they lie")
  t.check(comeIn(t) == "PSN", "one layer poisons")
  t.use("TOXIC_SPIKES")
  t.check(comeIn(t) == "TOX", "two layers poison badly")
  t.use("TOXIC_SPIKES")
  t.check(side.advToxicSpikes == 2 and said(t, "failed"), "a third layer fails")
  checkWhoIsPoisoned(t)
  t.use("RAPID_SPIN", { by = "them" })
  t.check(not side.advToxicSpikes and said(t, "blew away"), "Rapid Spin takes them away")
  t.use("TOXIC_SPIKES")
  t.types(t.them, t.TYPE.POISON)
  t.check(not comeIn(t) and not side.advToxicSpikes and said(t, "absorbed"), "a Poison type absorbs them")
  t.ad:clearStatus(t.them)
end

return T
