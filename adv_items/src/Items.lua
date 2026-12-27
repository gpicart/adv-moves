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
  -- The second batch (docs/dev/items-2-plan.md); its Berries are below.
  { "AIR_BALLOON", 711, "AIR BALLOON", 4000, "The holder floats\nuntil it is hit by\nan attack." },
  -- Cut as its name, for the same marts: the engine finds an item by either.
  { "WEAK_POLICY", 712, "WEAK POLICY", 4000, "A super effective\nhit sharply raises\nATTACK and SP. ATK." },
  { "FLAME_ORB", 713, "FLAME ORB", 4000, "Burns the holder\nwhile it is in\nbattle." },
  { "TOXIC_ORB", 714, "TOXIC ORB", 4000, "Badly poisons the\nholder while it is\nin battle." },
  { "HEAT_ROCK", 715, "HEAT ROCK", 4000, "SUNNY DAY lasts\nlonger when the\nholder uses it." },
  { "DAMP_ROCK", 716, "DAMP ROCK", 4000, "RAIN DANCE lasts\nlonger when the\nholder uses it." },
  { "SMOOTH_ROCK", 717, "SMOOTH ROCK", 4000, "SANDSTORM lasts\nlonger when the\nholder uses it." },
  { "ICY_ROCK", 718, "ICY ROCK", 4000, "HAIL lasts longer\nwhen the holder\nuses it." },
  { "LIGHT_CLAY", 719, "LIGHT CLAY", 4000, "The holder's REFLECT\nand LIGHT SCREEN\nlast longer." },
  { "POWER_HERB", 720, "POWER HERB", 4000, "Once a battle, the\nholder strikes with\nno turn to charge." },
  { "BIG_ROOT", 721, "BIG ROOT", 4000, "The holder gets more\nHP back from what it\ndrains." },
  { "WIDE_LENS", 722, "WIDE LENS", 4000, "A hold item that\nraises the accuracy\nof moves." },
}

-- The Berries that weaken a type, 723 to 740.  They go with the held items
-- in the bag: nobody plants one nor uses it from there.
Items.BERRIES = {
  { "OCCA", "FIRE" }, { "PASSHO", "WATER" }, { "WACAN", "ELECTRIC" }, { "RINDO", "GRASS" },
  { "YACHE", "ICE" }, { "CHOPLE", "FIGHTING" }, { "KEBIA", "POISON" }, { "SHUCA", "GROUND" },
  { "COBA", "FLYING" }, { "PAYAPA", "PSYCHIC" }, { "TANGA", "BUG" }, { "CHILAN", "NORMAL" },
  { "CHARTI", "ROCK" }, { "KASIB", "GHOST" }, { "HABAN", "DRAGON" }, { "COLBUR", "DARK" },
  { "BABIRI", "STEEL" }, { "ROSELI", "FAIRY" },
}
Items.FIRST_BERRY = 723

-- The id of the Berry that weakens a type, by the type's name.
Items.BERRY_OF = {}
for i, row in ipairs(Items.BERRIES) do
  local id = row[1] .. "_BERRY"
  local what = row[2] == "NORMAL" and "Weakens a %s\nmove, once a battle."
    or "Weakens a super\neffective %s\nmove, once a battle."
  Items.BERRY_OF[row[2]] = id
  Items.ROWS[#Items.ROWS + 1] = { id, Items.FIRST_BERRY + i - 1, row[1] .. " BERRY", 1000, what:format(row[2]) }
end

-- The last one the second clerk sells: the ones after it go on sale with the
-- clerk's own lists (docs/dev/items-2-plan.md, "The shop").
Items.LAST_SOLD = 710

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
