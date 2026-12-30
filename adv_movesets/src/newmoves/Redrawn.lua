-- The games' own moves that have a new animation with NEW MOVES on, by
-- number: { id =, anim =, install = } as in a new move's record.  Only what
-- is seen changes; the move does the same.
local Quake  -- of this folder; EARTHQUAKE's `install` loads it

return {
  [89] = {
    id = "EARTHQUAKE",
    anim = function(kit) return Quake.build(kit) end,
    install = function(_, load)
      Quake = load("newmoves.Quake")
      Quake.install(load)
    end,
  },
}
