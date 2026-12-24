-- The held items the later games added (docs/dev/items-plan.md): their
-- records, in the content registry of a Gen 3 game.  What each does in
-- battle is src/HeldEffects.lua's.
--
-- The numbers are fixed and the same in the five games: a save holds an
-- item by its number, so a row never changes its own nor takes another's.
local Items = {}

-- Descriptions: lines short enough for the bags of the five games.
Items.ROWS = {
  { "MUSCLE_BAND", 700, "MUSCLE BAND", 4000, "A hold item that\nraises the power of\nphysical moves." },
  { "WISE_GLASSES", 701, "WISE GLASSES", 4000, "A hold item that\nraises the power of\nspecial moves." },
  { "EXPERT_BELT", 702, "EXPERT BELT", 4000, "Raises the power of\nsuper effective\nmoves when held." },
  { "LIFE_ORB", 703, "LIFE ORB", 4000, "Raises the power of\nmoves, but costs HP\non each hit." },
  { "CHOICE_SPECS", 704, "CHOICE SPECS", 4000, "Raises SP. ATK, but\nallows the use of\nonly one move." },
  { "CHOICE_SCARF", 705, "CHOICE SCARF", 4000, "Raises SPEED, but\nallows the use of\nonly one move." },
  { "EVIOLITE", 706, "EVIOLITE", 2000, "Raises DEFENSE and\nSP. DEF if the\nholder can evolve." },
  { "ASSAULT_VEST", 707, "ASSAULT VEST", 4000, "Raises SP. DEF, but\nblocks the use of\nstatus moves." },
  { "FOCUS_SASH", 708, "FOCUS SASH", 4000, "At full HP, endures\none hit that would\nmake it faint." },
  { "ROCKY_HELMET", 709, "ROCKY HELMET", 4000, "Hurts the attacker\nthat makes direct\ncontact." },
  -- One word, as SILVERPOWDER: FireRed's marts cut a name at 12 letters.
  { "FAIRYFEATHER", 710, "FAIRYFEATHER", 1000, "A hold item that\nraises the power of\nFAIRY-type moves." },
}

-- The registry id of an item number, or nil when it is not one of ours.
Items.BY_NUMBER = {}
for _, row in ipairs(Items.ROWS) do Items.BY_NUMBER[row[2]] = row[1] end

-- Adds the records to `content` (mod.content).  Returns the ids the game
-- refused, with the reason.
function Items.register(content)
  local refused = {}
  for _, row in ipairs(Items.ROWS) do
    local ok, reason = content.items:register(row[1], {
      name = row[3], index = row[2], price = row[4], pocket = "ITEMS", description = row[5],
    })
    if not ok then refused[#refused + 1] = row[1] .. " (" .. tostring(reason) .. ")" end
  end
  return refused
end

return Items
