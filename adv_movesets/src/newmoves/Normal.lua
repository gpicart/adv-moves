-- New Normal moves (record format: docs/dev/new-moves.md).
local Anims = require((...):gsub("Normal$", "NormalAnims"))

local Moves = {}

Moves.GIGA_IMPACT = {
  name = "GIGA IMPACT", type = "NORMAL", power = 150, accuracy = 90, pp = 5,
  category = "physical", contact = true,
  effect = "RECHARGE",
  description = "A charge with full power. The user must rest next.",
  standIn = "HYPER_BEAM",
  anim = Anims.gigaImpact,
}

local SHELL_SMASH = {
  { "defense", -1 }, { "spDef", -1 }, { "attack", 2 }, { "spAtk", 2 }, { "speed", 2 },
}

-- The stages still free to move; none left, the move fails.
local function shellSmash(M, fx)
  local free = {}
  for _, change in ipairs(SHELL_SMASH) do
    local stage = M.user.stages[change[1]] or 0
    if stage * (change[2] > 0 and 1 or -1) < 6 then free[#free + 1] = change end
  end
  if #free == 0 then return "fail" end
  M:attackAnimation()
  for _, change in ipairs(free) do fx.stage(M, M.user, change[1], change[2]) end
end

Moves.SHELL_SMASH = {
  name = "SHELL SMASH", type = "NORMAL", power = 0, accuracy = 0, pp = 15,
  category = "status", target = "user",
  description = "Sharply ups ATTACK, SP. ATK, SPEED. Cuts both DEFs.",
  standIn = "SWORDS_DANCE",
  status = shellSmash,
  install = function(_, load) load("newmoves.Shell").install() end,
  anim = Anims.shellSmash,
}

return Moves
