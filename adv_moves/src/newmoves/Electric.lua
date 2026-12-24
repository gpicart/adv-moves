-- New Electric moves (record format: docs/dev/new-moves.md).
local Anims = require((...):gsub("Electric$", "ElectricAnims"))
local Moves = {}

local function yellow(kit) return kit.rgb(31, 27, 4) end

-- Sparks running around the target.
local function crackle(kit, spark)
  local steps = { kit.sound("SE_M_THUNDERBOLT2") }
  for i, at in ipairs({ { 5, 0 }, { -14, 10 }, { 16, 16 }, { -15, -12 }, { 22, -4 }, { -4, 6 } }) do
    steps[#steps + 1] = { spark({ at[1], at[2], 5, (i - 1) % 3 }), kit.delay(2) }
  end
  return steps
end

Moves.THUNDER_FANG = {
  name = "THUNDER FANG", type = "ELECTRIC", power = 65, accuracy = 95, pp = 15,
  category = "physical", contact = true,
  effect = "PARALYZE_HIT", chance = 10,
  description = "Shocking fangs. May cause PARALYSIS or flinching.",
  standIn = "THUNDERPUNCH",
  after = function(M, fx) fx.chance(M, "FLINCH", 10) end,
  -- Yellow fangs close, and the bolt strikes as they bite.
  anim = function(kit)
    local teeth, bolt = kit.part("BITE", "SharpTeeth"), kit.part("THUNDERPUNCH", "Lightning")
    local spark = kit.part("SPARK", "Electricity")
    return kit.script({
      kit.task("BlendBattleAnimPal", { 1, 1, 0, 8, 0 }, 10), kit.wait(),
      kit.sound("SE_M_BITE"),
      teeth({ 0, -32, 0, 0, 819, 10 }), teeth({ 0, 32, 4, 0, -819, 10 }),
      bolt({ 0, -48 }), kit.delay(1), bolt({ 0, -16 }), kit.delay(1), bolt({ 0, 16 }), kit.delay(8),
      kit.sound("SE_M_TRI_ATTACK2"), kit.shake("target", 4, 12), kit.flash(yellow(kit), { speed = 2 })[1],
      crackle(kit, spark), kit.wait(),
      kit.task("BlendBattleAnimPal", { 1, 1, 8, 0, 0 }, 10),
    }, { colors = { SHARP_TEETH = yellow(kit) }, behind = "target" })
  end,
}

Moves.WILD_CHARGE = {
  name = "WILD CHARGE", type = "ELECTRIC", power = 90, accuracy = 100, pp = 15,
  category = "physical", contact = true,
  effect = "RECOIL",
  description = "An electric tackle that also hurts the user.",
  standIn = "SPARK",
  install = function(_, load) load("newmoves.Pieces").install() end,
  anim = Anims.wildCharge,
}

Moves.DISCHARGE = {
  name = "DISCHARGE", type = "ELECTRIC", power = 80, accuracy = 100, pp = 15,
  category = "special", target = "foesAndAlly",
  effect = "PARALYZE_HIT", chance = 30,
  description = "Strikes all around. May cause paralysis.",
  standIn = "THUNDERBOLT",
  anim = Anims.discharge,
}

Moves.VOLT_SWITCH = {
  name = "VOLT SWITCH", type = "ELECTRIC", power = 70, accuracy = 100, pp = 20,
  category = "special",
  description = "Hits, then the user switches out.",
  standIn = "SHOCK_WAVE",
  install = function(env, load) load("newmoves.SwitchOut").install(env, load, "VOLT_SWITCH") end,
  anim = Anims.voltSwitch,
}

return Moves
