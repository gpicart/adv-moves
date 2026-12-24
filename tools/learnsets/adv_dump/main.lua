-- Prints the ROM's species and move tables for tools/learnsets.sh, one
-- tab-separated line each, before any other mod changes them (priority
-- 100 and no other mod in the run).  Not a mod to ship.
local function list(t, f)
  local out = {}
  for _, v in ipairs(t or {}) do out[#out + 1] = f and f(v) or tostring(v) end
  return table.concat(out, " ")
end

return function(mod)
  for id, r in mod.content.moves:each() do
    print(table.concat({ "MV", tostring(r.index), id,
      tostring(r.type), tostring(r.power or 0) }, "\t"))
  end
  local MoveLearn = require("src.core.game3.move_learn")
  local tutors = {}
  for i = 0, MoveLearn.tutorMoveCount() - 1 do
    tutors[#tutors + 1] = i
  end
  local moveName = {}
  for id, r in mod.content.moves:each() do moveName[r.index or -1] = id end
  for id, r in mod.content.pokemon:each() do
    local evo = {}
    for _, e in ipairs(r.evolutions or {}) do
      local s = {}
      for k, v in pairs(e) do s[#s + 1] = k .. "=" .. tostring(v) end
      table.sort(s)
      evo[#evo + 1] = table.concat(s, ",")
    end
    local tutor = {}
    local num = r.index
    for _, i in ipairs(tutors) do
      if num and MoveLearn.canLearnTutorMove(num, i) then
        tutor[#tutor + 1] = moveName[MoveLearn.tutorMove(i)] or tostring(i)
      end
    end
    print(table.concat({ "LS", tostring(r.dex), id,
      list(r.learnset, function(e) return e.level .. ":" .. e.move end),
      list(r.level1Moves), table.concat(evo, ";"), list(r.types),
      list(r.tmhm), list(r.eggMoves), table.concat(tutor, " ") }, "\t"))
  end
end
