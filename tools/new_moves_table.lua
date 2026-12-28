-- The list of the new moves in Markdown, by type (tools/new_moves_table.sh).
package.path = "./?.lua;" .. (os.getenv("ENGINE") or ".upstream") .. "/?.lua;" .. package.path
local function load(name) return require("adv_movesets.src." .. name) end
local Ids = load("newmoves.Ids")
local Machines, Tutors = load("Machines"), load("Tutors")
local set = load("NewMoves").collect(load)

local HEAD = [[
# The new moves

%d moves, nearly all of the later games, learned by level with MOVESETS on ADVANCE
(who and when: [dev/learnsets.md](dev/learnsets.md)). The NEW MOVES option
turns them off on the next start. Each has an animation of its own, made
from the game's pieces.

The effect is the text the game shows. "Without the mod" is the Gen 3 move
it turns into with NEW MOVES off, also the one contests treat it as.

## Where they are taught

%d TMs and %d tutor moves; the rest are learned by level only. Every
species that learns the move by TM or tutor in a later game learns it here.

A town's mart sells its TMs, at the end of the clerk's list, once its
leader is beaten. The TMs of the fifth to seventh towns also need five
badges, and those of the last one eight, whichever they are. The department
stores of Lilycove and Celadon sell every TM up to the number of badges.
With A Tale Across the Sea, a town's leader is their own region's. For the
marts and stores, the number of badges is the most you have in one region:
eight in one and two in another are eight, four and four are four. The
tutors count the badges of every region together.

%s

Tutors wear purple, teach for free and as often as asked. The first one
you come across walks up to you and tells you where the others are:

%s

Made by `tools/new_moves_table.sh`.]]

local function title(id)
  local special = { U_TURN = "U-turn", X_SCISSOR = "X-Scissor" }
  return special[id] or (id:lower():gsub("_", " "):gsub("%f[%a]%a", string.upper))
end

-- Town by badge, and Pokemon Center by tutor: Hoenn's and Kanto's.
local TOWNS = { "Rustboro / Pewter", "Slateport / Cerulean", "Mauville / Vermilion", "Lavaridge / Celadon",
  "Petalburg / Fuchsia", "Fortree / Saffron", "Mossdeep / Cinnabar", "Sootopolis / Viridian" }
local CENTERS = { "Verdanturf / Lavender", "Lilycove / Fuchsia", "Fortree / Saffron", "Sootopolis / Viridian",
  "Ever Grande's League / Indigo Plateau" }

local function townTable()
  local out = { "| Badge | Hoenn / Kanto | TMs |", "| --- | --- | --- |" }
  for badge, town in ipairs(TOWNS) do
    local list = {}
    for _, tm in ipairs(Machines.ROWS) do
      if tm[3] == badge then list[#list + 1] = tm[1] .. " " .. title(tm[2]) end
    end
    out[#out + 1] = ("| %d | %s | %s |"):format(badge, town, table.concat(list, ", "))
  end
  return table.concat(out, "\n")
end

local function tutorTable()
  local out, count = { "| Hoenn / Kanto | There from | Moves |", "| --- | --- | --- |" }, 0
  for i, tutor in ipairs(Tutors.ROWS) do
    local list = {}
    for _, id in ipairs(tutor.moves) do list[#list + 1] = title(id) end
    count = count + #list
    local from = tutor.badges == 0 and "the start" or tutor.badges .. " badges"
    out[#out + 1] = ("| %s | %s | %s |"):format(CENTERS[i], from, table.concat(list, ", "))
  end
  return table.concat(out, "\n"), count
end

local function row(rec)
  -- 1 is the game's own mark for a power worked out in battle.
  local function number(n) return n > 1 and tostring(n) or n == 1 and "varies" or "-" end
  return ("| %s | %s | %s | %s | %d | %s | %s |"):format(title(rec.id), rec.category, number(rec.power),
    number(rec.accuracy), rec.pp, rec.description, title(rec.standIn))
end

local tutors, taught = tutorTable()
print(HEAD:format(#Ids.LIST, #Machines.ROWS, taught, townTable(), tutors))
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
