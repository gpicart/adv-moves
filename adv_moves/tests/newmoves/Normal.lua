-- What each new Normal move does in battle (tests/drivers/new_moves.lua;
-- docs/dev/new-moves.md).
local T = {}

function T.GIGA_IMPACT(t)
  t.me.expMustRecharge = nil  -- the rest owed from the use before
  t.use("GIGA_IMPACT")
  t.check(t.me.expMustRecharge, "the user rests next")
  t.me.expMustRecharge = nil
  t.use("GIGA_IMPACT", { accuracy = 0 })
  t.check(not t.me.expMustRecharge, "not after a miss")
end

function T.SHELL_SMASH(t)
  local function stages()
    local s = {}
    for _, stat in ipairs({ "attack", "spAtk", "speed", "defense", "spDef" }) do s[#s + 1] = t.stage(t.me, stat) end
    return table.concat(s, " ")
  end
  t.use("SHELL_SMASH")
  t.check(stages() == "2 2 2 -1 -1", "stages " .. stages())
  t.use("SHELL_SMASH", { keep = true })
  t.use("SHELL_SMASH", { keep = true })
  t.check(stages() == "6 6 6 -3 -3", "three times: " .. stages())
  t.use("SHELL_SMASH", { keep = true })
  t.check(stages() == "6 6 6 -4 -4", "still cuts the defenses: " .. stages())
  t.me.stages.defense, t.me.stages.spDef = -6, -6
  t.use("SHELL_SMASH", { keep = true })
  t.check(table.concat(t.lines, " "):lower():find("failed"), "fails with nothing left to change")
end

return T
