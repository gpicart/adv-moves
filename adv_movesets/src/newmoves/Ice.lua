-- New Ice moves (record format: docs/dev/new-moves.md).
local Moves = {}

-- Pieces of their animations: a hit on the target (size 0, the big one, to
-- 3), `count` ice crystals flashing on it (all of them small ones, if
-- asked; the first ones silent, so that the hit is heard) and `count`
-- splinters thrown out of it.
local function hit(kit, x, y, size)
  return kit.part("ICICLE_SPEAR", "BasicHitSplat")({ x, y, 1, size }, { on = "target" })
end

local SPOTS = { { -10, -10 }, { 10, 20 }, { -5, 10 }, { 17, -12 }, { -15, 15 }, { 0, 0 }, { 20, 2 } }
local function crystals(kit, count, allSmall)
  local large, small = kit.part("ICE_BEAM", "IceCrystalHitLarge"), kit.part("ICE_BEAM", "IceCrystalHitSmall")
  local out = {}
  for i = 1, count do
    local crystal = i % 2 == 1 and not allSmall and large or small
    out[i] = { crystal({ SPOTS[i][1], SPOTS[i][2], 0 }), i > 3 and kit.sound("SE_M_ICY_WIND") or {}, kit.delay(3) }
  end
  return out
end

local function splinters(kit, count)
  local splinter, out = kit.part("ICE_BALL", "IceBallImpactShard"), {}
  for i = 1, count do out[i] = splinter() end
  return out
end

-- Triple Axel's kicks, 1 to 3: the user spins with ice round it and each
-- kick lands harder than the last.
local KICK = { { x = -14, y = -8, size = 2 }, { x = 12, y = 6, size = 1 }, { x = 0, y = -4, size = 0 } }
local function axel(kit, n)
  local at, blue, spin = KICK[n], kit.rgb(14, 24, 31), kit.part("RAPID_SPIN", "RapidSpin")
  return kit.script({
    kit.sound("SE_M_RAZOR_WIND2", "user"), spin({ 0, 0, 32, -32, 40, -4 }), spin({ 0, 0, 12, -32, 40, -3 }),
    kit.task("TranslateMonEllipticalRespectSide", { 0, 8 + n * 4, 4, 1, 4 }), kit.delay(12),
    kit.sound(n == 3 and "SE_M_MEGA_KICK2" or "SE_M_JUMP_KICK"),
    kit.part("BLAZE_KICK", "SpinningHandOrFoot")({ at.x, at.y, 1, 6 + n * 3 }, { on = "target" }), kit.delay(6 + n * 3),
    n == 3 and kit.flash(blue, { on = "target", speed = 2 })[1] or {},
    hit(kit, at.x, at.y, at.size), kit.shake("target", 1 + n * 2, 4 + n * 2), splinters(kit, n * 4),
    n == 3 and crystals(kit, 6) or {},
  }, { colors = { IMPACT = blue, RAPID_SPIN = blue } })
end

local shards, pieces  -- newmoves/IceShards.lua and Pieces.lua, once installed

local ICE_STAR = {
  { points = 11, outer = 34, inner = 14, short = 0.62, color = { 3, 9, 22 } },
  { points = 11, outer = 29, inner = 12, short = 0.62, color = { 12, 22, 31 } },
  { points = 9, outer = 18, inner = 8, short = 0.7, angle = 13, color = { 31, 31, 31 } },
}

-- Chunks of ice freeze in the air round the user, point at the target and
-- fly one after another; the last one bursts.
local function iceShard(kit)
  local dark = kit.rgb(2, 4, 12)
  local function shade(from, to) return kit.task("BlendBattleAnimPal", { 1, 0, from, to, dark }, 10) end
  local function lands(sound) return { kit.sound(sound), kit.shake("target", 2, 3), kit.delay(3) } end
  return kit.script({
    shade(0, 8), kit.sound("SE_M_ICY_WIND", "user"), shards.volley(),
    kit.delay(shards.LAUNCH - 1), kit.sound("SE_M_GUST2", "both"), kit.delay(shards.FLIGHT),
    lands("SE_M_HORN_ATTACK"), lands("SE_M_HORN_ATTACK"),
    kit.sound("SE_M_BRICK_BREAK"), pieces.star({ x = 0, y = 0, frames = 2, hold = 3, fade = 6, layers = ICE_STAR }),
    kit.flash(kit.rgb(14, 24, 31), { speed = 1, strength = 12 })[1],
    kit.shake("target", 5, 10), kit.wait(), shade(8, 0),
  })
end

-- Quick Attack's flags: King's Rock works with a move that only goes first.
Moves.ICE_SHARD = {
  name = "ICE SHARD", type = "ICE", power = 40, accuracy = 100, pp = 30,
  category = "physical", priority = 1,
  effect = "QUICK_ATTACK", flags = { kingsRock = true },
  description = "Throws chunks of ice. It always goes first.",
  standIn = "QUICK_ATTACK",
  install = function(_, load)
    shards, pieces = load("newmoves.IceShards"), load("newmoves.Pieces")
    shards.install()
    pieces.install()
  end,
  anim = iceShard,
}

Moves.ICE_FANG = {
  name = "ICE FANG", type = "ICE", power = 65, accuracy = 95, pp = 15,
  category = "physical", contact = true,
  effect = "FREEZE_HIT", chance = 10,
  description = "Bites with ice. May freeze or cause flinching.",
  standIn = "ICE_PUNCH",
  after = function(M, fx) fx.chance(M, "FLINCH", 10) end,
  -- Jaws of ice close on the target, and the bite breaks out in small ice.
  anim = function(kit)
    local jaw, blue = kit.part("BITE", "SharpTeeth"), kit.rgb(12, 22, 31)
    return kit.script({
      kit.task("BlendBattleAnimPal", { 1, 1, 0, 6, 0 }, 10), kit.wait(),
      kit.sound("SE_M_BITE"), jaw({ 0, -32, 0, 0, 819, 10 }), jaw({ 0, 32, 4, 0, -819, 10 }), kit.delay(10),
      kit.sound("SE_M_VITAL_THROW2"), hit(kit, 0, 0, 1), kit.shake("target", 4, 10), splinters(kit, 10),
      kit.flash(blue, { on = "target", speed = 2 })[1], crystals(kit, 7, true),
      kit.wait(), kit.task("BlendBattleAnimPal", { 1, 1, 6, 0, 0 }, 10),
    }, { colors = { SHARP_TEETH = blue, IMPACT = blue } })
  end,
}

Moves.ICICLE_CRASH = {
  name = "ICICLE CRASH", type = "ICE", power = 85, accuracy = 90, pp = 10,
  category = "physical",
  effect = "FLINCH_HIT", chance = 30,
  description = "Drops big icicles. It may cause flinching.",
  standIn = "ICE_PUNCH",
  -- Big icicles drop on the target from above, one after another.
  anim = function(kit)
    local icicle, dark, fall = kit.part("ICICLE_SPEAR", "IcicleSpear"), kit.rgb(2, 4, 12), {}
    local spots = { -18, 16, -4, 22, 0 }
    for i, x in ipairs(spots) do  -- each lands as the next one is on its way
      fall[i] = { icicle({ 104 + x, -104, x, 4, 13, 0 }), kit.delay(6),
        i > 1 and { kit.sound("SE_M_ROCK_THROW"), hit(kit, spots[i - 1], 8, 2), splinters(kit, 2) } or {} }
    end
    return kit.script({
      kit.task("BlendBattleAnimPal", { 1, 1, 0, 6, dark }, 10), kit.shake("target", 3, 20), fall,
      kit.delay(6), kit.sound("SE_M_STRENGTH"), hit(kit, 0, 4, 0), kit.shake("target", 7, 12), crystals(kit, 7),
      kit.task("BlendBattleAnimPal", { 1, 1, 6, 0, dark }, 10),
    }, { colors = { IMPACT = kit.rgb(12, 24, 31) } })
  end,
}

-- Triple Kick, twice as strong: 20, 40 and 60, each kick with its own
-- accuracy check.  The engine hands each kick's power (10, 20, 30) to the
-- damage formula; without one it is the AI asking, about the whole move.
Moves.TRIPLE_AXEL = {
  name = "TRIPLE AXEL", type = "ICE", power = 20, accuracy = 90, pp = 10,
  category = "physical", contact = true,
  effect = "TRIPLE_KICK", flags = { kingsRock = true },
  description = "Three spinning kicks, each stronger than the last.",
  standIn = "TRIPLE_KICK",
  powerRule = function() return 120 end,
  install = function(env)
    env.Patch.wrap(env.Damage, "calc", "adv_movesets.tripleaxel", function(original, attacker, defender, move, opts)
      if type(move) ~= "table" or move.id ~= "TRIPLE_AXEL" or not (opts and opts.power) then
        return original(attacker, defender, move, opts)
      end
      local own = setmetatable({ power = opts.power * 2 }, { __index = opts })
      return original(attacker, defender, move, own)
    end)
  end,
  anim = function(kit) return kit.byTurn(axel(kit, 1), axel(kit, 2), axel(kit, 3)) end,
}

return Moves
