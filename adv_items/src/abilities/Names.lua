-- The 62 abilities Gen 3 lacks and its Pokemon have hidden in the later
-- games (docs/dev/abilities-plan.md): the number the engine knows each by
-- and what the summary says of it, in the words of the games' own.
--
-- No save holds these numbers (src/abilities/Slot.lua): a row may move.
local Names = {}

Names.FIRST = 1001

Names.ROWS = {
  -- Damage and critical hits
  { "SHEER_FORCE", "Trades effects for power." },
  { "TECHNICIAN", "Ups weaker moves' power." },
  { "ADAPTABILITY", "Ups moves of its own type." },
  { "MULTISCALE", "Halves damage at full HP." },
  { "TINTED_LENS", "Ups “not very effective”." },
  { "SNIPER", "Ups critical hits further." },
  { "RECKLESS", "Ups moves with recoil." },
  { "IRON_FIST", "Ups punching moves." },
  { "SAND_FORCE", "Ups power in a sandstorm." },
  { "RIVALRY", "Fights its own gender harder." },
  { "ANALYTIC", "Ups power if moving last." },
  { "TOXIC_BOOST", "Ups ATTACK if poisoned." },
  { "SUPER_LUCK", "Lands more critical hits." },
  { "SKILL_LINK", "Multi-hit moves hit 5 times." },
  { "SCRAPPY", "Can hit GHOST-type POKéMON." },
  { "LIGHT_METAL", "Halves its weight." },
  { "HEAVY_METAL", "Doubles its weight." },
  -- Speed, accuracy, weather and end of turn
  { "QUICK_FEET", "Ups SPEED if suffering." },
  { "SAND_RUSH", "Raises SPEED in a sandstorm." },
  { "UNBURDEN", "Ups SPEED once item is used." },
  { "PRANKSTER", "Status moves go first." },
  { "TANGLED_FEET", "Ups evasion if confused." },
  { "WONDER_SKIN", "Status moves often miss." },
  { "SNOW_CLOAK", "Ups evasion in hail." },
  { "SOLAR_POWER", "Trades HP for power in sun." },
  { "ICE_BODY", "Slight HP recovery in hail." },
  { "DRY_SKIN", "Gains HP by water, not heat." },
  { "HYDRATION", "Heals status in rain." },
  { "LEAF_GUARD", "Prevents status in sunshine." },
  { "MOODY", "Ups a stat, lowers another." },
  { "HARVEST", "May regrow a used BERRY." },
  { "HEALER", "May heal its partner." },
  { "OVERCOAT", "Blocks weather and powders." },
  -- Hits, contact and stat stages
  { "RATTLED", "Ups SPEED if scared." },
  { "WEAK_ARMOR", "Hits cut DEFENSE, up SPEED." },
  { "JUSTIFIED", "Ups ATTACK if hit by DARK." },
  { "MOXIE", "Ups ATTACK with each KO." },
  { "POISON_TOUCH", "May poison by touching." },
  { "AFTERMATH", "Hurts the one that KOs it." },
  { "CURSED_BODY", "May disable a move hitting it." },
  { "PICKPOCKET", "Steals an item on contact." },
  { "ANGER_POINT", "Critical hits max its ATTACK." },
  { "STEADFAST", "Ups SPEED if flinching." },
  { "SAP_SIPPER", "GRASS moves raise ATTACK." },
  { "STORM_DRAIN", "Draws WATER, ups SP. ATK." },
  { "DEFIANT", "Lowered stats raise ATTACK." },
  { "CONTRARY", "Inverts stat changes." },
  { "BIG_PECKS", "Prevents DEFENSE reduction." },
  -- Coming in, leaving, and the ones that bend the rules
  { "REGENERATOR", "Heals HP upon switching out." },
  { "FRISK", "Finds the foe's item." },
  { "ANTICIPATION", "Senses dangerous moves." },
  { "UNNERVE", "Foes can't eat BERRIES." },
  { "IMPOSTER", "Transforms into the foe." },
  { "PROTEAN", "Turns into its move's type." },
  { "UNAWARE", "Ignores foe's stat changes." },
  { "INFILTRATOR", "Goes through barriers." },
  { "MAGIC_GUARD", "Only hurt by attacks." },
  { "MAGIC_BOUNCE", "Reflects status moves." },
  { "TELEPATHY", "Avoids its partner's moves." },
  { "FRIEND_GUARD", "Shields its partner." },
  { "GLUTTONY", "Eats some BERRIES earlier." },
  { "HONEY_GATHER", "Gathers HONEY." },
}

Names.BY_NUMBER = {}
for i, row in ipairs(Names.ROWS) do
  Names.BY_NUMBER[Names.FIRST + i - 1] = { key = row[1], name = (row[1]:gsub("_", " ")), text = row[2] }
end

-- env = { Adapter, Pokemon, SummaryData, Patch }: the engine finds each by
-- its number, as it does the games' own.
function Names.install(env)
  for number, row in pairs(Names.BY_NUMBER) do env.Adapter.ABILITY_BY_ID[number] = row.key end
  env.Patch.wrap(env.Pokemon, "abilityName", "adv_items.abilities", function(original, id)
    local row = Names.BY_NUMBER[tonumber(id)]
    return row and row.name or original(id)
  end)
  env.Patch.wrap(env.SummaryData, "abilityDescription", "adv_items.abilities", function(original, id, name)
    local row = Names.BY_NUMBER[tonumber(id)]
    return row and row.text or original(id, name)
  end)
end

return Names
