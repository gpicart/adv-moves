-- Animations of the new Electric moves (docs/dev/new-moves.md, AnimKit.lua).
local Pieces = require((...):gsub("ElectricAnims$", "Pieces"))
local piece = Pieces.piece

local Anims = {}

local function yellow(kit) return kit.rgb(31, 27, 4) end

local BOLT = { 0, 2, 2, 2, 3 }  -- pictures of LIGHTNING: thin, branched, dying (1 is a white flare)

-- Short bolts that snap all over a Pokemon's body, `times` rounds of them.
local function static(kit, on, times)
  local out = {}
  local spots = { { -20, -14, 35 }, { 18, 4, -25 }, { -4, 10, 80 }, { 8, -20, -60 }, { -22, 10, -10 }, { 22, -12, 50 } }
  for i = 1, times * 3 do
    local a, b = spots[(i - 1) % 6 + 1], spots[(i + 2) % 6 + 1]
    out[i] = { i % 3 == 1 and kit.sound("SE_M_THUNDERBOLT2", on) or {} }
    for n, at in ipairs({ a, b }) do
      out[i][n + 1] = piece("LIGHTNING", { on = on, x = at[1], y = at[2], angle = at[3] + i * 20, scale = 0.8,
        frames = 10, show = BOLT, flip = n == 2 })
    end
    out[i][4] = kit.delay(5)
  end
  return out
end

-- A native bolt from the sky, `x` pixels from the target's middle.
local function thunder(kit, x)
  local bolt = kit.part("THUNDERPUNCH", "Lightning")
  local on = { on = "target" }
  return { bolt({ x, -48 }, on), kit.delay(1), bolt({ x, -16 }, on), kit.delay(1), bolt({ x, 16 }, on) }
end

local function dark(kit, from, to) return kit.task("BlendBattleAnimPal", { 1, 1, from, to, 0 }, 10) end

-- Bolts wrap the user, and it rams the target with all of them.
function Anims.wildCharge(kit)
  local splat = kit.part("TACKLE", "BasicHitSplat")
  return kit.script({
    dark(kit, 0, 8), kit.task("BlendBattleAnimPal", { 2, 1, 0, 8, yellow(kit) }, 10), kit.shake("user", 2, 24),
    static(kit, "user", 2), kit.wait(),
    Pieces.dash(kit, { splat({ 0, 0, 1, 0 }), kit.sound("SE_M_TAKE_DOWN"), kit.shake("target", 7, 14),
      kit.flash(yellow(kit), { speed = 2, times = 2 })[1], static(kit, "target", 1) }),
    kit.wait(), kit.task("BlendBattleAnimPal", { 2, 1, 8, 0, yellow(kit) }, 10), dark(kit, 8, 0),
  }, { colors = { IMPACT = yellow(kit) } })
end

-- Rays leaving the user in every direction, each of two bolts in a line.
local function rays(from)
  return Pieces.burst(8, function(_, dx, dy, degrees)
    local out = {}
    for n = 0, 1 do
      local near, far = 24 + n * 30, 52 + n * 44
      out[n + 1] = piece("LIGHTNING", { on = "user", x = dx * near, y = dy * near, toX = dx * far, toY = dy * far,
        angle = degrees - 90, scale = 1, toScale = 1.4, frames = 14, show = { 0, 1, 2, 2, 2, 2, 3 }, flip = n == 1 })
    end
    return out
  end, from)
end

-- The user gathers bolts on its body and lets them go as rays all around.
function Anims.discharge(kit)
  local function volley(from) return { kit.sound("SE_M_THUNDERBOLT", "user"), rays(from), kit.delay(9) } end
  return kit.script({
    dark(kit, 0, 9), kit.task("BlendMonInAndOut", { 0, yellow(kit), 12, 1, 2 }, 5), kit.sound("SE_M_CHARGE", "user"),
    static(kit, "user", 2), kit.wait(), kit.shake("user", 3, 14),
    volley(0), volley(22.5), kit.sound("SE_M_TRI_ATTACK2"), thunder(kit, -10), kit.shake("target", 5, 16),
    kit.flash(yellow(kit), { speed = 1, times = 2 })[1], volley(0), thunder(kit, 12), kit.wait(), dark(kit, 9, 0),
  })
end

-- The user runs in and hits, lightning breaks out, and it runs back.
function Anims.voltSwitch(kit)
  local splat = kit.part("TACKLE", "BasicHitSplat")
  return kit.script({
    dark(kit, 0, 7), kit.task("BlendBattleAnimPal", { 2, 1, 0, 9, yellow(kit) }, 10), kit.sound("SE_M_CHARGE", "user"),
    kit.wait(),
    Pieces.dash(kit, { splat({ 0, 0, 1, 0 }), kit.sound("SE_M_TRI_ATTACK2"), kit.shake("target", 5, 14),
      thunder(kit, 0), kit.flash(yellow(kit), { speed = 2, times = 2 })[1], static(kit, "target", 1) }),
    kit.wait(), kit.task("BlendBattleAnimPal", { 2, 1, 9, 0, yellow(kit) }, 10), dark(kit, 7, 0),
  }, { colors = { IMPACT = yellow(kit) } })
end

return Anims
