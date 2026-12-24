-- The list of the new moves in Markdown, by type (tools/new_moves_table.sh).
package.path = "./?.lua;" .. (os.getenv("ENGINE") or ".upstream") .. "/?.lua;" .. package.path
local function load(name) return require("adv_moves.src." .. name) end
local Ids = load("newmoves.Ids")
local set = load("NewMoves").collect(load)

local HEAD = [[
# The new moves

%d moves of the later games, learned by level with MOVESETS on ADVANCE
(who and when: [dev/learnsets.md](dev/learnsets.md)). The NEW MOVES option
turns them off on the next start. Each has an animation of its own, made
from the game's pieces.

The effect is the text the game shows. "Without the mod" is the Gen 3 move
it turns into with NEW MOVES off, also the one contests treat it as.
Made by `tools/new_moves_table.sh`.]]

local function title(id)
  local special = { U_TURN = "U-turn", X_SCISSOR = "X-Scissor" }
  return special[id] or (id:lower():gsub("_", " "):gsub("%f[%a]%a", string.upper))
end

local function row(rec)
  -- 1 is the game's own mark for a power worked out in battle.
  local function number(n) return n > 1 and tostring(n) or n == 1 and "varies" or "-" end
  return ("| %s | %s | %s | %s | %d | %s | %s |"):format(title(rec.id), rec.category, number(rec.power),
    number(rec.accuracy), rec.pp, rec.description, title(rec.standIn))
end

print(HEAD:format(#Ids.LIST))
for _, typeName in ipairs(Ids.TYPES) do
  local rows = {}
  for _, id in ipairs(Ids.LIST) do
    local rec = set.records[id]
    if rec and rec.type == typeName:upper() then rows[#rows + 1] = row(rec) end
  end
  print(("\n## %s\n\n| Move | Category | Power | Accuracy | PP | Effect | Without the mod |"):format(typeName))
  print("| --- | --- | --- | --- | --- | --- | --- |")
  print(table.concat(rows, "\n"))
end
